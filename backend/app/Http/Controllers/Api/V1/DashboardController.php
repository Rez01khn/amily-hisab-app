<?php
namespace App\Http\Controllers\Api\V1;
use App\Http\Controllers\Api\V1\Concerns\ResolvesFamily;
use App\Http\Controllers\Controller;
use App\Services\LedgerService;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    use ResolvesFamily;

    public function __invoke(Request $request, LedgerService $ledger)
    {
        $family = $this->family($request);
        $month = $request->query('month', now()->format('Y-m'));
        if (! preg_match('/^\d{4}-\d{2}$/', $month)) {
            return response()->json(['message' => 'month must be YYYY-MM'], 422);
        }
        return response()->json([
            'family' => ['id' => $family->id, 'name' => $family->name, 'currency' => $family->currency],
            'summary' => $ledger->monthSummary($family, $month),
            'members' => $ledger->memberReport($family, $month),
            'categories' => $ledger->categoryReport($family, $month),
            'accounts' => $family->accounts()->where('is_active', true)->with('owner')
                ->orderBy('id')->get()->map->toPublicArray(),
        ]);
    }
}
