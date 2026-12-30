<?php
namespace App\Http\Controllers\Api\V1;
use App\Http\Controllers\Api\V1\Concerns\ResolvesFamily;
use App\Http\Controllers\Controller;
use App\Models\Account;
use App\Models\AuditLog;
use App\Models\Family;
use App\Models\FamilyMember;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class FamilyController extends Controller
{
    use ResolvesFamily;

    /** Create a family; creator becomes the first member (no admin, everyone equal). */
    public function store(Request $request)
    {
        $user = $request->user();
        if ($user->activeMembership() || $user->pendingMembership()) {
            return response()->json(['message' => 'You already belong to a family. Leave it first.'], 422);
        }
        $data = $request->validate([
            'family_name' => ['required','string','max:120'],
            'relation' => ['required', Rule::in(FamilyMember::RELATIONS)],
            'custom_relation' => ['nullable','string','max:60'],
            'is_earning' => ['required','boolean'],
        ]);

        $family = DB::transaction(function () use ($data, $user) {
            $family = Family::create(['name' => $data['family_name']]);
            $member = FamilyMember::create([
                'family_id' => $family->id,
                'user_id' => $user->id,
                'display_name' => $user->name,
                'relation' => $data['relation'],
                'custom_relation' => $data['custom_relation'] ?? null,
                'is_earning' => $data['is_earning'],
                'status' => 'active',
                'joined_at' => now(),
            ]);
            // Starter cash account so the first entry is one tap away.
            Account::create([
                'family_id' => $family->id, 'owner_member_id' => $member->id,
                'name' => 'Cash', 'type' => 'cash', 'opening_balance_paisa' => 0,
            ]);
            AuditLog::record($family->id, $member->id, 'family.created', 'family', $family->id);
            return $family;
        });

        $me = $user->fresh()->activeMembership();
        return response()->json([
            'family' => ['id' => $family->id, 'name' => $family->name, 'currency' => $family->currency],
            'my_member' => $me->toPublicArray(),
        ], 201);
    }

    public function show(Request $request)
    {
        $family = $this->family($request);
        return response()->json(['family' => [
            'id' => $family->id, 'name' => $family->name, 'currency' => $family->currency,
            'member_count' => $family->activeMembers()->count(),
        ]]);
    }

    /** Member list: name + relation + earning only. No email/phone/user id. */
    public function members(Request $request)
    {
        $family = $this->family($request);
        $members = $family->members()->where('status','active')->with('fundedBy')
            ->orderBy('joined_at')->get()->map->toPublicArray();
        return response()->json(['members' => $members]);
    }

    /** Update own relation / earning status / funded-by. */
    public function updateMyMember(Request $request)
    {
        $me = $this->membership($request);
        $data = $request->validate([
            'relation' => ['sometimes', Rule::in(FamilyMember::RELATIONS)],
            'custom_relation' => ['nullable','string','max:60'],
            'is_earning' => ['sometimes','boolean'],
            'funded_by_member_id' => ['nullable','integer'],
        ]);
        if (array_key_exists('funded_by_member_id', $data) && $data['funded_by_member_id'] !== null) {
            $funder = $this->familyMember($me->family, (int) $data['funded_by_member_id']);
            if (! $funder || $funder->id === $me->id) {
                return response()->json(['message' => 'Funded-by must be another active family member.'], 422);
            }
        }
        if (($data['is_earning'] ?? $me->is_earning) === true) {
            $data['funded_by_member_id'] = $data['funded_by_member_id'] ?? $me->funded_by_member_id;
        }
        $me->update($data);
        return response()->json(['my_member' => $me->fresh()->load('fundedBy')->toPublicArray()]);
    }

    public function leave(Request $request)
    {
        $me = $this->membership($request);
        AuditLog::record($me->family_id, $me->id, 'member.left', 'family_member', $me->id);
        $me->update(['status' => 'left', 'left_at' => now()]);
        return response()->json(['message' => 'You left the family. Your past entries stay in the family hisab.']);
    }
}
