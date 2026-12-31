<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Api\V1\Concerns\ResolvesFamily;
use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Category;
use App\Models\Subcategory;
use App\Models\Transaction;
use App\Models\TransactionItem;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

/**
 * One ledger for everything: income / expense / transfer / savings / adjustment.
 * Supports both single expense (category + subcategory) and multi-item shopping transactions.
 */
class TransactionController extends Controller
{
    use ResolvesFamily;

    public function index(Request $request)
    {
        $family = $this->family($request);
        $q = Transaction::where('family_id', $family->id)
            ->with([
                'category',
                'subcategory',
                'account',
                'fromAccount',
                'toAccount',
                'spentBy',
                'fundedBy',
                'createdBy',
                'items.category',
                'items.subcategory',
            ]);

        if ($date = $request->query('date')) { // YYYY-MM-DD
            $q->whereDate('transaction_date', $date);
        } elseif ($month = $request->query('month')) { // YYYY-MM
            $q->whereYear('transaction_date', substr($month, 0, 4))
                ->whereMonth('transaction_date', substr($month, 5, 2));
        } elseif ($year = $request->query('year')) { // YYYY
            $q->whereYear('transaction_date', $year);
        }

        if ($type = $request->query('type')) {
            $q->where('type', $type);
        }
        if ($member = $request->query('member_id')) {
            $q->where('spent_by_member_id', (int) $member);
        }
        if ($category = $request->query('category_id')) {
            $catId = (int) $category;
            $q->where(fn ($w) => $w->where('category_id', $catId)
                ->orWhereHas('items', fn ($iq) => $iq->where('category_id', $catId)));
        }
        if ($subcategory = $request->query('subcategory_id')) {
            $subId = (int) $subcategory;
            $q->where(fn ($w) => $w->where('subcategory_id', $subId)
                ->orWhereHas('items', fn ($iq) => $iq->where('subcategory_id', $subId)));
        }
        if ($scope = $request->query('scope')) {
            $q->where('scope', $scope);
        }
        if ($search = $request->query('search')) {
            $q->where(fn ($w) => $w->where('payee', 'like', "%{$search}%")
                ->orWhere('note', 'like', "%{$search}%")
                ->orWhereHas('items', fn ($iq) => $iq->where('item_name', 'like', "%{$search}%")));
        }

        $page = $q->orderByDesc('transaction_date')
            ->orderByDesc('id')
            ->paginate(min((int) $request->query('per_page', 50), 200));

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

        $existing = Transaction::where('family_id', $family->id)
            ->where('client_uuid', $data['client_uuid'])
            ->first();
        if ($existing) {
            return response()->json(['transaction' => $this->present($existing), 'duplicate' => true]);
        }

        [$payload, $items, $error] = $this->buildPayload($family, $me, $data);
        if ($error) {
            return response()->json(['message' => $error], 422);
        }

        if (! empty($data['receipt_base64'])) {
            $payload['receipt_path'] = $this->saveReceiptBase64($data['receipt_base64'], $family->id);
        }

        $tx = DB::transaction(function () use ($payload, $items, $family) {
            $created = Transaction::create($payload);
            foreach ($items as $item) {
                TransactionItem::create($item + [
                    'family_id' => $family->id,
                    'transaction_id' => $created->id,
                ]);
            }
            return $created;
        });

        return response()->json(['transaction' => $this->present($tx)], 201);
    }

    public function update(Request $request, int $id)
    {
        $me = $this->membership($request);
        $family = $me->family;
        $tx = Transaction::where('family_id', $family->id)->where('id', $id)->first();
        abort_if($tx === null, 404);

        $data = $request->has('items')
            ? $this->validatePayload($request, partial: true)
            : $this->validatePayload($request, partial: true);

        $merged = array_merge($tx->only([
            'type',
            'amount_paisa',
            'category_id',
            'subcategory_id',
            'account_id',
            'from_account_id',
            'to_account_id',
            'spent_by_member_id',
            'funded_by_member_id',
            'payee',
            'source',
            'note',
            'meta',
            'scope',
            'is_shopping',
        ]), $data);
        $merged['transaction_date'] = $data['transaction_date'] ?? $tx->transaction_date->format('Y-m-d');

        [$payload, $items, $error] = $this->buildPayload($family, $me, $merged, $tx->client_uuid);
        if ($error) {
            return response()->json(['message' => $error], 422);
        }

        if (! empty($data['receipt_base64'])) {
            $payload['receipt_path'] = $this->saveReceiptBase64($data['receipt_base64'], $family->id);
        }

        DB::transaction(function () use ($tx, $payload, $items, $family, $data) {
            $tx->update($payload);
            if (array_key_exists('items', $data)) {
                $tx->items()->delete();
                foreach ($items as $item) {
                    TransactionItem::create($item + [
                        'family_id' => $family->id,
                        'transaction_id' => $tx->id,
                    ]);
                }
            }
        });

        AuditLog::record($family->id, $me->id, 'transaction.updated', 'transaction', $tx->id);
        return response()->json(['transaction' => $this->present($tx->fresh())]);
    }

    public function destroy(Request $request, int $id)
    {
        $me = $this->membership($request);
        $tx = Transaction::where('family_id', $me->family_id)->where('id', $id)->first();
        abort_if($tx === null, 404);
        $tx->delete();
        AuditLog::record($me->family_id, $me->id, 'transaction.deleted', 'transaction', $tx->id);
        return response()->json(['message' => 'Entry deleted.']);
    }

    private function validatePayload(Request $request, bool $partial = false): array
    {
        $req = $partial ? 'sometimes' : 'required';
        return $request->validate([
            'client_uuid' => [$partial ? 'sometimes' : 'required', 'string', 'max:64'],
            'type' => [$req, Rule::in(Transaction::TYPES)],
            'amount_paisa' => [$req, 'integer', 'not_in:0'],
            'category_id' => ['nullable', 'integer'],
            'subcategory_id' => ['nullable', 'integer'],
            'account_id' => ['nullable', 'integer'],
            'from_account_id' => ['nullable', 'integer'],
            'to_account_id' => ['nullable', 'integer'],
            'spent_by_member_id' => ['nullable', 'integer'],
            'funded_by_member_id' => ['nullable', 'integer'],
            'payee' => ['nullable', 'string', 'max:160'],
            'source' => ['nullable', Rule::in(['salary', 'bonus', 'extra', 'other'])],
            'note' => ['nullable', 'string', 'max:500'],
            'meta' => ['nullable', 'array'],
            'scope' => ['nullable', Rule::in(['shared', 'personal'])],
            'is_shopping' => ['nullable', 'boolean'],
            'receipt_base64' => ['nullable', 'string'],
            'transaction_date' => [$req, 'date'],
            'items' => ['nullable', 'array'],
            'items.*.item_name' => ['required_with:items', 'string', 'max:160'],
            'items.*.category_id' => ['required_with:items', 'integer'],
            'items.*.subcategory_id' => ['nullable', 'integer'],
            'items.*.quantity' => ['required_with:items', 'numeric', 'gt:0'],
            'items.*.unit' => ['nullable', 'string', 'max:32'],
            'items.*.unit_price_paisa' => ['required_with:items', 'integer', 'min:0'],
            'items.*.total_price_paisa' => ['nullable', 'integer', 'min:0'],
        ]);
    }

    /** @return array{0: ?array, 1: array, 2: ?string} */
    private function buildPayload($family, $me, array $data, ?string $keepUuid = null): array
    {
        $type = $data['type'];
        $amount = (int) $data['amount_paisa'];
        if ($type !== 'adjustment' && $amount <= 0) {
            return [null, [], 'Amount must be positive.'];
        }

        $spentBy = isset($data['spent_by_member_id'])
            ? $this->familyMember($family, (int) $data['spent_by_member_id'])
            : $me;
        if (! $spentBy) {
            return [null, [], 'Spender must be an active family member.'];
        }

        $fundedById = $data['funded_by_member_id'] ?? null;
        if ($fundedById !== null && ! $this->familyMember($family, (int) $fundedById)) {
            return [null, [], 'Funded-by must be an active family member.'];
        }
        if ($fundedById === null) {
            $fundedById = (! $spentBy->is_earning && $spentBy->funded_by_member_id)
                ? $spentBy->funded_by_member_id
                : $spentBy->id;
        }

        $accountId = $data['account_id'] ?? null;
        $fromId = $data['from_account_id'] ?? null;
        $toId = $data['to_account_id'] ?? null;
        $validAccount = fn ($id) => $id !== null && $family->accounts()->where('id', (int) $id)->exists();

        if ($type === 'transfer') {
            if (! $validAccount($fromId) || ! $validAccount($toId) || (int) $fromId === (int) $toId) {
                return [null, [], 'Transfer needs two different family accounts.'];
            }
            $accountId = null;
        } else {
            if (! $validAccount($accountId)) {
                return [null, [], 'Select a family account (bank/bKash/Nagad/cash).'];
            }
            $fromId = $toId = null;
        }

        $validCategory = fn ($id) => Category::where('id', (int) $id)
            ->where(fn ($q) => $q->whereNull('family_id')->orWhere('family_id', $family->id))
            ->exists();

        $validSubcategory = fn ($id, $catId) => Subcategory::where('id', (int) $id)
            ->where('category_id', (int) $catId)
            ->where(fn ($q) => $q->whereNull('family_id')->orWhere('family_id', $family->id))
            ->exists();

        $categoryId = $data['category_id'] ?? null;
        if ($categoryId !== null && ! $validCategory($categoryId)) {
            return [null, [], 'Category not found.'];
        }

        $subcategoryId = $data['subcategory_id'] ?? null;
        if ($subcategoryId !== null) {
            if ($categoryId === null || ! $validSubcategory($subcategoryId, $categoryId)) {
                return [null, [], 'Subcategory does not belong to the selected category.'];
            }
        }

        $rawItems = $data['items'] ?? [];
        $items = [];
        $isShopping = (bool) ($data['is_shopping'] ?? false) || ! empty($rawItems);

        if (! empty($rawItems)) {
            if ($type !== 'expense') {
                return [null, [], 'Shopping items are only supported on expense transactions.'];
            }
            $itemsTotal = 0;
            foreach ($rawItems as $raw) {
                $catId = (int) $raw['category_id'];
                if (! $validCategory($catId)) {
                    return [null, [], 'Item category not found.'];
                }
                $subId = isset($raw['subcategory_id']) ? (int) $raw['subcategory_id'] : null;
                if ($subId !== null && ! $validSubcategory($subId, $catId)) {
                    return [null, [], 'Item subcategory does not belong to its category.'];
                }
                $qty = (float) $raw['quantity'];
                $unitPrice = (int) $raw['unit_price_paisa'];
                $totalPrice = isset($raw['total_price_paisa'])
                    ? (int) $raw['total_price_paisa']
                    : (int) round($qty * $unitPrice);

                $itemsTotal += $totalPrice;
                $items[] = [
                    'item_name' => trim($raw['item_name']),
                    'category_id' => $catId,
                    'subcategory_id' => $subId,
                    'quantity' => $qty,
                    'unit' => $raw['unit'] ?? null,
                    'unit_price_paisa' => $unitPrice,
                    'total_price_paisa' => $totalPrice,
                ];
            }

            if ($itemsTotal !== $amount) {
                return [null, [], "Transaction total ({$amount}) must equal sum of items ({$itemsTotal})."];
            }
            // If no top-level category_id set on shopping tx, default to first item's category
            if ($categoryId === null && ! empty($items)) {
                $categoryId = $items[0]['category_id'];
            }
        }

        return [[
            'family_id' => $family->id,
            'client_uuid' => $keepUuid ?? $data['client_uuid'],
            'type' => $type,
            'amount_paisa' => $amount,
            'category_id' => $categoryId,
            'subcategory_id' => $subcategoryId,
            'account_id' => $accountId,
            'from_account_id' => $fromId,
            'to_account_id' => $toId,
            'spent_by_member_id' => $spentBy->id,
            'funded_by_member_id' => (int) $fundedById,
            'created_by_member_id' => $me->id,
            'payee' => $data['payee'] ?? null,
            'source' => $data['source'] ?? null,
            'note' => $data['note'] ?? null,
            'meta' => $data['meta'] ?? null,
            'scope' => $data['scope'] ?? 'shared',
            'is_shopping' => $isShopping,
            'transaction_date' => $data['transaction_date'],
        ], $items, null];
    }

    private function saveReceiptBase64(string $b64, int $familyId): ?string
    {
        $clean = preg_replace('/^data:image\/\w+;base64,/', '', $b64);
        $bytes = base64_decode($clean, true);
        if ($bytes === false) {
            return null;
        }
        $path = "receipts/{$familyId}/" . Str::uuid() . '.jpg';
        Storage::disk('public')->put($path, $bytes);
        return $path;
    }

    private function present(Transaction $tx): array
    {
        return $tx->load([
            'category',
            'subcategory',
            'account',
            'fromAccount',
            'toAccount',
            'spentBy',
            'fundedBy',
            'createdBy',
            'items.category',
            'items.subcategory',
        ])->toPublicArray();
    }
}
