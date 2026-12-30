<?php
namespace App\Http\Controllers\Api\V1;
use App\Http\Controllers\Api\V1\Concerns\ResolvesFamily;
use App\Http\Controllers\Controller;
use App\Models\Account;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AccountController extends Controller
{
    use ResolvesFamily;

    public function index(Request $request)
    {
        $family = $this->family($request);
        return response()->json(['accounts' => $family->accounts()->where('is_active', true)
            ->with('owner')->orderBy('id')->get()->map->toPublicArray()]);
    }

    public function store(Request $request)
    {
        $family = $this->family($request);
        $data = $request->validate([
            'name' => ['required','string','max:80'],
            'type' => ['required', Rule::in(Account::TYPES)],
            'owner_member_id' => ['nullable','integer'],
            'opening_balance_paisa' => ['nullable','integer','min:0'],
        ]);
        if (! empty($data['owner_member_id']) && ! $this->familyMember($family, (int)$data['owner_member_id'])) {
            return response()->json(['message' => 'Owner must be an active family member.'], 422);
        }
        $account = Account::create([
            'family_id' => $family->id,
            'owner_member_id' => $data['owner_member_id'] ?? $this->membership($request)->id,
            'name' => $data['name'], 'type' => $data['type'],
            'opening_balance_paisa' => $data['opening_balance_paisa'] ?? 0,
        ]);
        return response()->json(['account' => $account->load('owner')->toPublicArray()], 201);
    }

    public function update(Request $request, int $id)
    {
        $family = $this->family($request);
        $account = $family->accounts()->where('id', $id)->first();
        abort_if($account === null, 404);
        $data = $request->validate([
            'name' => ['sometimes','string','max:80'],
            'is_active' => ['sometimes','boolean'],
        ]);
        $account->update($data);
        return response()->json(['account' => $account->fresh()->load('owner')->toPublicArray()]);
    }
}
