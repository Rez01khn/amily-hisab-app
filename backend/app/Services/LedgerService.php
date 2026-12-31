<?php

namespace App\Services;

use App\Models\Category;
use App\Models\Family;
use App\Models\Subcategory;
use App\Models\Transaction;
use Carbon\Carbon;

/**
 * All money math lives here. Integer paisa only.
 * Baki taka = opening + income - expense - savings (+/- adjustment).
 * Category & Subcategory reports compute from item-level amounts when a transaction has items,
 * and from transaction.amount_paisa when it does not — never double counting.
 */
class LedgerService
{
    public function monthSummary(Family $family, string $month): array
    {
        $start = Carbon::createFromFormat('Y-m', $month)->startOfMonth();
        $end = $start->copy()->endOfMonth();
        $base = Transaction::where('family_id', $family->id);

        $sum = fn ($q) => (int) $q->sum('amount_paisa');
        $income  = $sum((clone $base)->where('type', 'income')->whereBetween('transaction_date', [$start, $end]));
        $expense = $sum((clone $base)->where('type', 'expense')->whereBetween('transaction_date', [$start, $end]));
        $savings = $sum((clone $base)->where('type', 'savings')->whereBetween('transaction_date', [$start, $end]));
        $adjust  = $sum((clone $base)->where('type', 'adjustment')->whereBetween('transaction_date', [$start, $end]));

        $openingAccounts = (int) $family->accounts()->sum('opening_balance_paisa');
        $before = fn (string $type) => $sum((clone $base)->where('type', $type)->where('transaction_date', '<', $start));
        $opening = $openingAccounts + $before('income') - $before('expense') - $before('savings') + $before('adjustment');

        $savingsTotal = $sum((clone $base)->where('type', 'savings'));

        return [
            'month' => $month,
            'opening_balance_paisa' => $opening,
            'income_paisa' => $income,
            'expense_paisa' => $expense,
            'savings_paisa' => $savings,
            'savings_total_paisa' => $savingsTotal,
            'adjustment_paisa' => $adjust,
            'remaining_paisa' => $opening + $income - $expense - $savings + $adjust,
        ];
    }

    public function memberReport(Family $family, string $month): array
    {
        $start = Carbon::createFromFormat('Y-m', $month)->startOfMonth();
        $end = $start->copy()->endOfMonth();
        return $this->memberReportRange($family, $start, $end);
    }

    public function categoryReport(Family $family, string $month): array
    {
        $start = Carbon::createFromFormat('Y-m', $month)->startOfMonth();
        $end = $start->copy()->endOfMonth();
        return $this->categoryReportRange($family, $start, $end);
    }

    public function analytics(Family $family, string $period, string $value): array
    {
        [$start, $end, $prevStart, $prevEnd] = match ($period) {
            'daily' => [
                Carbon::parse($value)->startOfDay(),
                Carbon::parse($value)->endOfDay(),
                Carbon::parse($value)->subDay()->startOfDay(),
                Carbon::parse($value)->subDay()->endOfDay(),
            ],
            'yearly' => [
                Carbon::createFromDate((int) $value, 1, 1)->startOfYear(),
                Carbon::createFromDate((int) $value, 12, 31)->endOfYear(),
                Carbon::createFromDate((int) $value - 1, 1, 1)->startOfYear(),
                Carbon::createFromDate((int) $value - 1, 12, 31)->endOfYear(),
            ],
            default => [
                Carbon::createFromFormat('Y-m', $value)->startOfMonth(),
                Carbon::createFromFormat('Y-m', $value)->endOfMonth(),
                Carbon::createFromFormat('Y-m', $value)->subMonth()->startOfMonth(),
                Carbon::createFromFormat('Y-m', $value)->subMonth()->endOfMonth(),
            ],
        };

        $totalExpense = (int) Transaction::where('family_id', $family->id)
            ->where('type', 'expense')
            ->whereBetween('transaction_date', [$start, $end])
            ->sum('amount_paisa');

        $prevExpense = (int) Transaction::where('family_id', $family->id)
            ->where('type', 'expense')
            ->whereBetween('transaction_date', [$prevStart, $prevEnd])
            ->sum('amount_paisa');

        $changePercent = $prevExpense > 0
            ? round((($totalExpense - $prevExpense) * 100) / $prevExpense, 1)
            : ($totalExpense > 0 ? 100.0 : 0.0);

        $categories = $this->categoryReportRange($family, $start, $end);
        $members = $this->memberReportRange($family, $start, $end);
        $trends = $this->spendingTrends($family, $period, $start, $end);

        return [
            'period' => $period,
            'value' => $value,
            'total_expense_paisa' => $totalExpense,
            'previous_expense_paisa' => $prevExpense,
            'change_percent' => $changePercent,
            'highest_category' => $categories[0] ?? null,
            'categories' => $categories,
            'members' => $members,
            'trends' => $trends,
        ];
    }

    private function categoryReportRange(Family $family, Carbon $start, Carbon $end): array
    {
        $txs = Transaction::where('family_id', $family->id)
            ->where('type', 'expense')
            ->whereBetween('transaction_date', [$start, $end])
            ->with('items')
            ->get();

        $catTotals = [];
        $catCounts = [];
        $subTotals = [];

        foreach ($txs as $tx) {
            if ($tx->items->isNotEmpty()) {
                foreach ($tx->items as $item) {
                    $cid = $item->category_id ?? 0;
                    $sid = $item->subcategory_id ?? 0;
                    $amt = (int) $item->total_price_paisa;
                    $catTotals[$cid] = ($catTotals[$cid] ?? 0) + $amt;
                    $catCounts[$cid] = ($catCounts[$cid] ?? 0) + 1;
                    if ($sid > 0) {
                        $subTotals[$cid][$sid] = ($subTotals[$cid][$sid] ?? 0) + $amt;
                    }
                }
            } else {
                $cid = $tx->category_id ?? 0;
                $sid = $tx->subcategory_id ?? 0;
                $amt = (int) $tx->amount_paisa;
                $catTotals[$cid] = ($catTotals[$cid] ?? 0) + $amt;
                $catCounts[$cid] = ($catCounts[$cid] ?? 0) + 1;
                if ($sid > 0) {
                    $subTotals[$cid][$sid] = ($subTotals[$cid][$sid] ?? 0) + $amt;
                }
            }
        }

        $grand = array_sum($catTotals);
        arsort($catTotals);

        $catIds = array_filter(array_keys($catTotals));
        $cats = Category::whereIn('id', $catIds)->get()->keyBy('id');

        $allSubIds = [];
        foreach ($subTotals as $subs) {
            $allSubIds = array_merge($allSubIds, array_keys($subs));
        }
        $subsMap = Subcategory::whereIn('id', array_unique($allSubIds))->get()->keyBy('id');

        $result = [];
        foreach ($catTotals as $cid => $total) {
            $cat = $cid > 0 ? ($cats[$cid] ?? null) : null;
            $subList = [];
            if (! empty($subTotals[$cid])) {
                arsort($subTotals[$cid]);
                foreach ($subTotals[$cid] as $sid => $sTotal) {
                    $sub = $subsMap[$sid] ?? null;
                    $subList[] = [
                        'subcategory_id' => $sid,
                        'name' => $sub?->name ?? 'Other',
                        'name_bn' => $sub?->name_bn ?? ($sub?->name ?? 'অন্যান্য'),
                        'total_paisa' => $sTotal,
                        'percent' => $total > 0 ? round($sTotal * 100 / $total, 1) : 0,
                    ];
                }
            }

            $result[] = [
                'category_id' => $cid > 0 ? $cid : null,
                'category_name' => $cat?->name ?? 'Other',
                'category_name_bn' => $cat?->name_bn ?? ($cat?->name ?? 'অন্যান্য'),
                'icon' => $cat?->icon ?? 'dots',
                'color' => $cat?->color ?? '#64748B',
                'total_paisa' => $total,
                'count' => $catCounts[$cid] ?? 0,
                'percent' => $grand > 0 ? round($total * 100 / $grand, 1) : 0,
                'subcategories' => $subList,
            ];
        }

        return $result;
    }

    private function memberReportRange(Family $family, Carbon $start, Carbon $end): array
    {
        $rows = [];
        $txs = Transaction::where('family_id', $family->id)
            ->whereBetween('transaction_date', [$start, $end])
            ->with('items')
            ->get();

        $catIds = $txs->pluck('category_id')
            ->merge($txs->flatMap(fn ($t) => $t->items->pluck('category_id')))
            ->filter()->unique()->all();
        $cats = Category::whereIn('id', $catIds)->get()->keyBy('id');

        foreach ($family->members()->whereIn('status', ['active', 'left'])->with('fundedBy')->get() as $m) {
            $memberTxs = $txs->where('spent_by_member_id', $m->id);
            $income = (int) $memberTxs->where('type', 'income')->sum('amount_paisa');
            $expenseTxs = $memberTxs->where('type', 'expense');
            $spent = (int) $expenseTxs->sum('amount_paisa');
            $shared = (int) $expenseTxs->where('scope', 'shared')->sum('amount_paisa');
            $personal = (int) $expenseTxs->where('scope', 'personal')->sum('amount_paisa');
            $funded = (int) $txs->where('type', 'expense')->where('funded_by_member_id', $m->id)->sum('amount_paisa');

            // Top category for this member (item-aware)
            $memberCats = [];
            foreach ($expenseTxs as $et) {
                if ($et->items->isNotEmpty()) {
                    foreach ($et->items as $it) {
                        $cid = $it->category_id ?? 0;
                        $memberCats[$cid] = ($memberCats[$cid] ?? 0) + (int) $it->total_price_paisa;
                    }
                } else {
                    $cid = $et->category_id ?? 0;
                    $memberCats[$cid] = ($memberCats[$cid] ?? 0) + (int) $et->amount_paisa;
                }
            }
            arsort($memberCats);
            $topCid = ! empty($memberCats) ? array_key_first($memberCats) : null;
            $topCat = $topCid ? ($cats[$topCid] ?? null) : null;

            $rows[] = array_merge($m->toPublicArray(), [
                'income_paisa' => $income,
                'spent_paisa' => $spent,
                'funded_paisa' => $funded,
                'shared_paisa' => $shared,
                'personal_paisa' => $personal,
                'top_category_name' => $topCat?->name,
                'top_category_name_bn' => $topCat?->name_bn,
            ]);
        }

        return $rows;
    }

    private function spendingTrends(Family $family, string $period, Carbon $start, Carbon $end): array
    {
        $txs = Transaction::where('family_id', $family->id)
            ->where('type', 'expense')
            ->whereBetween('transaction_date', [$start, $end])
            ->get(['amount_paisa', 'transaction_date']);

        if ($period === 'yearly') {
            $byMonth = array_fill(1, 12, 0);
            foreach ($txs as $t) {
                $m = (int) $t->transaction_date->format('n');
                $byMonth[$m] += (int) $t->amount_paisa;
            }
            $out = [];
            foreach ($byMonth as $m => $amt) {
                $out[] = ['label' => sprintf('%02d', $m), 'total_paisa' => $amt];
            }
            return $out;
        }

        // Daily or Monthly: group by day of month (last 6-10 buckets or all days)
        $byDay = [];
        foreach ($txs as $t) {
            $d = $t->transaction_date->format('d');
            $byDay[$d] = ($byDay[$d] ?? 0) + (int) $t->amount_paisa;
        }
        ksort($byDay);
        $out = [];
        foreach ($byDay as $d => $amt) {
            $out[] = ['label' => $d, 'total_paisa' => $amt];
        }
        return $out;
    }
}
