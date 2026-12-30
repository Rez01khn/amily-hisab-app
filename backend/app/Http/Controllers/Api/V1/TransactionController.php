<?php
namespace App\Http\Controllers\Api\V1;
use App\Http\Controllers\Api\V1\Concerns\ResolvesFamily;
use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Category;
use App\Models\Transaction;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/**
 * One ledger for everything: income / expense / transfer / savings / adjustment.
 * - amount_paisa is always an integer (signed only for adjustment).
 * - client_uuid makes retries safe: same uuid = same entry, never double.
 * - spent_by = ke khoroch korlo, funded_by = kar taka theke gelo.
 *   For a non-earning spender, funded_by defaults to their funded-by member.
 */
class TransactionController extends Controller
{
    use ResolvesFamily;

    public function index(Request $request)
    {
        $family = $this->family($request);
        $q = Transaction::where('family_id', $family->id)
            ->with(['category','account','fromAccount','toAccount','spentBy','fundedBy','createdBy']);

        if ($month = $request->query('month')) { // YYYY-MM
            $q->whereYear('transaction_date', substr($month,0,4))->whereMonth('transaction_date', substr($month,5,2));
        }
        if ($type = $request->query('type')) $q->where('type', $type);
        if ($member = $request->query('member_id')) $q->where('spent_by_member_id', (int)$member);
        if ($category = $request->query('category_id')) $q->where('category_id', (int)$category);
        if ($scope = $request->query('scope')) $q->where('scope', $scope);
        if ($search = $request->query('search')) {
            $q->where(fn ($w) => $w->where('payee','like',"%{$search}%")->orWhere('note','like',"%{$search}%"));
        }
        $page = $q->orderByDesc('transaction_date')->orderByDesc('id')
            ->paginate(min((int)$request->query('per_page', 50), 200));

        return response()->json([
            'transactions' => collect($page->items())->map->toPublicArray(),
            'current_page' => $page->currentPage(),
            'last_page' => $page->lastPage(),
            'total' => $page->total(),
        ]);
    }

    public function store(Request $request)
    {
        $me = $this->membership($request);
        $family = $me->family;
        $data = $this->validatePayload($request);

        // Idempotency: a retry with the same client_uuid returns the same entry.
        $existing = Transaction::where('family_id', $family->id)
            ->where('client_uuid', $data['client_uuid'])->first();
        if ($existing) {
            return response()->json(['transaction' => $this->present($existing), 'duplicate' => true]);
        }

        [$payload, $error] = $this->buildPayload($family, $me, $data);
        if ($error) return response()->json(['message' => $error], 422);

        $tx = Transaction::create($payload);
        return response()->json(['transaction' => $this->present($tx)], 201);
    }

    public function update(Request $request, int $id)
    {
        $me = $this->membership($request);
        $family = $me->family;
        $tx = Transaction::where('family_id', $family->id)->where('id', $id)->first();
        abort_if($tx === null, 404); // other family's entry: not found, nothing leaked
        $data = $this->validatePayload($request, partial: true);
        $merged = array_merge($tx->only([
            'type','amount_paisa','category_id','account_id','from_account_id','to_account_id',
            'spent_by_member_id','funded_by_member_id','payee','source','note','scope',
        ]), $data);
        $merged['transaction_date'] = $data['transaction_date'] ?? $tx->transaction_date->format('Y-m-d');
        [$payload, $error] = $this->buildPayload($family, $me, $merged, $tx->client_uuid);
        if ($error) return response()->json(['message' => $error], 422);
        $tx->update($payload);
        AuditLog::record($family->id, $me->id, 'transaction.updated', 'transaction', $tx->id);
        return response()->json(['transaction' => $this->present($tx->fresh())]);
    }

    public function destroy(Request $request, int $id)
    {
        $me = $this->membership($request);
        $tx = Transaction::where('family_id', $me->family_id)->where('id', $id)->first();
        abort_if($tx === null, 404);
        $tx->delete(); // soft delete: totals recalculate, record remains for audit
        AuditLog::record($me->family_id, $me->id, 'transaction.deleted', 'transaction', $tx->id);
        return response()->json(['message' => 'Entry deleted.']);
    }

    private function validatePayload(Request $request, bool $partial = false): array
    {
        $req = $partial ? 'sometimes' : 'required';
        return $request->validate([
            'client_uuid' => [$partial ? 'sometimes' : 'required','string','max:64'],
            'type' => [$req, Rule::in(Transaction::TYPES)],
            'amount_paisa' => [$req,'integer','not_in:0'],
            'category_id' => ['nullable','integer'],
            'account_id' => ['nullable','integer'],
            'from_account_id' => ['nullable','integer'],
            'to_account_id' => ['nullable','integer'],
            'spent_by_member_id' => ['nullable','integer'],
            'funded_by_member_id' => ['nullable','integer'],
            'payee' => ['nullable','string','max:160'],
            'source' => ['nullable', Rule::in(['salary','bonus','extra','other'])],
            'note' => ['nullable','string','max:500'],
            'scope' => ['nullable', Rule::in(['shared','personal'])],
            'transaction_date' => [$req,'date'],
        ]);
    }

    /** @return array{0: ?array, 1: ?string} [payload, error] */
    private function buildPayload($family, $me, array $data, ?string $keepUuid = null): array
    {
        $type = $data['type'];
        $amount = (int) $data['amount_paisa'];
        if ($type !== 'adjustment' && $amount <= 0) {
            return [null, 'Amount must be positive.'];
        }
        $spentBy = isset($data['spent_by_member_id'])
            ? $this->familyMember($family, (int)$data['spent_by_member_id']) : $me;
        if (! $spentBy) return [null, 'Spender must be an active family member.'];

        $fundedById = $data['funded_by_member_id'] ?? null;
        if ($fundedById !== null && ! $this->familyMember($family, (int)$fundedById)) {
            return [null, 'Funded-by must be an active family member.'];
        }
        if ($fundedById === null) {
            // Non-earning spender: kar taka theke gelo defaults to their funder.
            $fundedById = (! $spentBy->is_earning && $spentBy->funded_by_member_id)
                ? $spentBy->funded_by_member_id
                : $spentBy->id;
        }

        $accountId = $data['account_id'] ?? null;
        $fromId = $data['from_account_id'] ?? null;
        $toId = $data['to_account_id'] ?? null;
        $validAccount = fn ($id) => $id !== null && $family->accounts()->where('id',(int)$id)->exists();

        if ($type === 'transfer') {
            if (! $validAccount($fromId) || ! $validAccount($toId) || (int)$fromId === (int)$toId) {
                return [null, 'Transfer needs two different family accounts.'];
            }
            $accountId = null;
        } else {
            if (! $validAccount($accountId)) {
                return [null, 'Select a family account (bank/bKash/Nagad/cash).'];
            }
            $fromId = $toId = null;
        }

        $categoryId = $data['category_id'] ?? null;
        if ($categoryId !== null) {
            $ok = Category::where('id',(int)$categoryId)
                ->where(fn ($q) => $q->whereNull('family_id')->orWhere('family_id',$family->id))->exists();
            if (! $ok) return [null, 'Category not found.'];
        }

        return [[
            'family_id' => $family->id,
            'client_uuid' => $keepUuid ?? $data['client_uuid'],
            'type' => $type,
            'amount_paisa' => $amount,
            'category_id' => $categoryId,
            'account_id' => $accountId,
            'from_account_id' => $fromId,
            'to_account_id' => $toId,
            'spent_by_member_id' => $spentBy->id,
            'funded_by_member_id' => (int) $fundedById,
            'created_by_member_id' => $me->id,
            'payee' => $data['payee'] ?? null,
            'source' => $data['source'] ?? null,
            'note' => $data['note'] ?? null,
            'scope' => $data['scope'] ?? 'shared',
            'transaction_date' => $data['transaction_date'],
        ], null];
    }

    private function present(Transaction $tx): array
    {
        return $tx->load(['category','account','fromAccount','toAccount','spentBy','fundedBy','createdBy'])
            ->toPublicArray();
    }
}
