<?php
namespace App\Services;
use App\Models\Family;
use App\Models\Transaction;
use Carbon\Carbon;

/**
 * All money math lives here. Integer paisa only.
 * Baki taka = opening + income - expense - savings (+/- adjustment).
 * Transfers move money between accounts/members; family total never changes.
 */
class LedgerService
{
    public function monthSummary(Family $family, string $month): array
    {
        $start = Carbon::createFromFormat('Y-m', $month)->startOfMonth();
        $end = $start->copy()->endOfMonth();
        $base = Transaction::where('family_id', $family->id);

        $sum = fn ($q) => (int) $q->sum('amount_paisa');
        $income  = $sum((clone $base)->where('type','income')->whereBetween('transaction_date',[$start,$end]));
        $expense = $sum((clone $base)->where('type','expense')->whereBetween('transaction_date',[$start,$end]));
        $savings = $sum((clone $base)->where('type','savings')->whereBetween('transaction_date',[$start,$end]));
        $adjust  = $sum((clone $base)->where('type','adjustment')->whereBetween('transaction_date',[$start,$end]));

        // Carry-forward opening: account openings + net of everything before this month.
        $openingAccounts = (int) $family->accounts()->sum('opening_balance_paisa');
        $before = fn (string $type) => $sum((clone $base)->where('type',$type)->where('transaction_date','<',$start));
        $opening = $openingAccounts + $before('income') - $before('expense') - $before('savings') + $before('adjustment');

        $savingsTotal = $sum((clone $base)->where('type','savings'));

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
        $rows = [];
        foreach ($family->members()->whereIn('status',['active','left'])->with('fundedBy')->get() as $m) {
            $base = Transaction::where('family_id',$family->id)->whereBetween('transaction_date',[$start,$end]);
            $rows[] = array_merge($m->toPublicArray(), [
                'income_paisa' => (int)(clone $base)->where('type','income')->where('spent_by_member_id',$m->id)->sum('amount_paisa'),
                'spent_paisa' => (int)(clone $base)->where('type','expense')->where('spent_by_member_id',$m->id)->sum('amount_paisa'),
                // Kar taka theke gelo: expenses funded by this member.
                'funded_paisa' => (int)(clone $base)->where('type','expense')->where('funded_by_member_id',$m->id)->sum('amount_paisa'),
            ]);
        }
        return $rows;
    }

    public function categoryReport(Family $family, string $month): array
    {
        $start = Carbon::createFromFormat('Y-m', $month)->startOfMonth();
        $end = $start->copy()->endOfMonth();
        $rows = Transaction::where('family_id',$family->id)->where('type','expense')
            ->whereBetween('transaction_date',[$start,$end])
            ->selectRaw('category_id, SUM(amount_paisa) as total, COUNT(*) as cnt')
            ->groupBy('category_id')->orderByDesc('total')->get();
        $grand = (int) $rows->sum('total');
        $names = \App\Models\Category::whereIn('id', $rows->pluck('category_id')->filter())->pluck('name','id');
        return $rows->map(fn ($r) => [
            'category_id' => $r->category_id,
            'category_name' => $r->category_id ? ($names[$r->category_id] ?? 'Other') : 'Other',
            'total_paisa' => (int) $r->total,
            'count' => (int) $r->cnt,
            'percent' => $grand > 0 ? round($r->total * 100 / $grand, 1) : 0,
        ])->all();
    }
}
