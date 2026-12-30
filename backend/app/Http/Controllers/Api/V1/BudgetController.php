<?php
namespace App\Http\Controllers\Api\V1;
use App\Http\Controllers\Api\V1\Concerns\ResolvesFamily;
use App\Http\Controllers\Controller;
use App\Models\Budget;
use App\Models\Category;
use App\Models\Transaction;
use Carbon\Carbon;
use Illuminate\Http\Request;

class BudgetController extends Controller
{
    use ResolvesFamily;

    public function index(Request $request)
    {
        $family = $this->family($request);
        $month = $request->query('month', now()->format('Y-m'));
        $start = Carbon::createFromFormat('Y-m', $month)->startOfMonth();
        $end = $start->copy()->endOfMonth();

        $budgets = $family->budgets()->with('category')->get()->map(function ($b) use ($family, $start, $end) {
            $spent = (int) Transaction::where('family_id',$family->id)->where('type','expense')
                ->where('category_id',$b->category_id)->whereBetween('transaction_date',[$start,$end])
                ->sum('amount_paisa');
            $percent = $b->monthly_limit_paisa > 0 ? round($spent * 100 / $b->monthly_limit_paisa, 1) : 0;
            return [
                'id' => $b->id,
                'category_id' => $b->category_id,
                'category_name' => $b->category?->name,
                'monthly_limit_paisa' => (int) $b->monthly_limit_paisa,
                'spent_paisa' => $spent,
                'remaining_paisa' => (int) $b->monthly_limit_paisa - $spent,
                'percent_used' => $percent,
                'warning' => $percent >= 100 ? 'over' : ($percent >= 80 ? 'near' : null),
            ];
        });
        return response()->json(['month' => $month, 'budgets' => $budgets]);
    }

    public function store(Request $request)
    {
        $family = $this->family($request);
        $data = $request->validate([
            'category_id' => ['required','integer'],
            'monthly_limit_paisa' => ['required','integer','min:1'],
        ]);
        $ok = Category::where('id',$data['category_id'])
            ->where(fn ($q) => $q->whereNull('family_id')->orWhere('family_id',$family->id))->exists();
        if (! $ok) return response()->json(['message' => 'Category not found.'], 422);

        $budget = Budget::updateOrCreate(
            ['family_id' => $family->id, 'category_id' => $data['category_id']],
            ['monthly_limit_paisa' => $data['monthly_limit_paisa']]
        );
        return response()->json(['budget' => [
            'id' => $budget->id, 'category_id' => $budget->category_id,
            'monthly_limit_paisa' => (int) $budget->monthly_limit_paisa,
        ]], 201);
    }

    public function destroy(Request $request, int $id)
    {
        $family = $this->family($request);
        $budget = $family->budgets()->where('id', $id)->first();
        abort_if($budget === null, 404);
        $budget->delete();
        return response()->json(['message' => 'Budget removed.']);
    }
}
