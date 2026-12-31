<?php
namespace App\Http\Controllers\Api\V1;
use App\Http\Controllers\Api\V1\Concerns\ResolvesFamily;
use App\Http\Controllers\Controller;
use App\Models\Transaction;
use App\Services\LedgerService;
use Carbon\Carbon;
use Illuminate\Http\Request;

class ReportController extends Controller
{
    use ResolvesFamily;

    public function categories(Request $request, LedgerService $ledger)
    {
        $family = $this->family($request);
        $month = $this->month($request);
        return response()->json(['month' => $month, 'categories' => $ledger->categoryReport($family, $month)]);
    }

    public function members(Request $request, LedgerService $ledger)
    {
        $family = $this->family($request);
        $month = $this->month($request);
        return response()->json(['month' => $month, 'members' => $ledger->memberReport($family, $month)]);
    }

    public function compare(Request $request, LedgerService $ledger)
    {
        $family = $this->family($request);
        $month = $this->month($request);
        $prev = Carbon::createFromFormat('Y-m', $month)->subMonth()->format('Y-m');
        $cur = $ledger->monthSummary($family, $month);
        $old = $ledger->monthSummary($family, $prev);
        return response()->json([
            'current' => $cur, 'previous' => $old,
            'diff' => [
                'income_paisa' => $cur['income_paisa'] - $old['income_paisa'],
                'expense_paisa' => $cur['expense_paisa'] - $old['expense_paisa'],
                'savings_paisa' => $cur['savings_paisa'] - $old['savings_paisa'],
            ],
        ]);
    }

    public function analytics(Request $request, LedgerService $ledger)
    {
        $family = $this->family($request);
        $period = $request->query('period', 'monthly');
        if (! in_array($period, ['daily', 'monthly', 'yearly'], true)) {
            $period = 'monthly';
        }
        $defaultValue = match ($period) {
            'daily' => now()->format('Y-m-d'),
            'yearly' => now()->format('Y'),
            default => now()->format('Y-m'),
        };
        $value = $request->query('value', $defaultValue);
        return response()->json($ledger->analytics($family, $period, $value));
    }

    /** Month hisab as CSV (opens in Excel). Amounts in taka with 2 decimals. */
    public function exportCsv(Request $request)
    {
        $family = $this->family($request);
        $month = $this->month($request);
        $start = Carbon::createFromFormat('Y-m', $month)->startOfMonth();
        $end = $start->copy()->endOfMonth();
        $rows = Transaction::where('family_id',$family->id)
            ->whereBetween('transaction_date',[$start,$end])
            ->with(['category','account','fromAccount','toAccount','spentBy','fundedBy'])
            ->orderBy('transaction_date')->orderBy('id')->get();

        return response()->streamDownload(function () use ($rows) {
            $out = fopen('php://output', 'w');
            fwrite($out, "\xEF\xBB\xBF"); // Excel UTF-8 BOM for Bangla text
            fputcsv($out, ['Date','Type','Amount (BDT)','Category','Ke khoroch korlo','Kar taka theke gelo','Kothay/Kake','Ki jonno','Account','Scope']);
            foreach ($rows as $t) {
                fputcsv($out, [
                    $t->transaction_date->format('Y-m-d'), $t->type,
                    number_format($t->amount_paisa / 100, 2, '.', ''),
                    $t->category?->name, $t->spentBy?->display_name, $t->fundedBy?->display_name,
                    $t->payee, $t->note,
                    $t->account?->name ?? trim(($t->fromAccount?->name ?? '').' -> '.($t->toAccount?->name ?? '')),
                    $t->scope,
                ]);
            }
            fclose($out);
        }, "family-hisab-{$month}.csv", ['Content-Type' => 'text/csv']);
    }

    private function month(Request $request): string
    {
        $month = $request->query('month', now()->format('Y-m'));
        abort_unless(preg_match('/^\d{4}-\d{2}$/', $month), 422, 'month must be YYYY-MM');
        return $month;
    }
}
