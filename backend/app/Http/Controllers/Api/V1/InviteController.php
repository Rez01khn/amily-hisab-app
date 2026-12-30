<?php
namespace App\Http\Controllers\Api\V1;
use App\Http\Controllers\Api\V1\Concerns\ResolvesFamily;
use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\FamilyInvite;
use App\Models\FamilyMember;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/**
 * Joining a family: invite code only. No user search, no ID sharing.
 * Code is random, hashed in DB, one-time, 24h expiry, revocable.
 * After entering the code the joiner sends a request; any existing active
 * member can approve (there is no admin).
 */
class InviteController extends Controller
{
    use ResolvesFamily;

    public function store(Request $request)
    {
        $me = $this->membership($request);
        [$invite, $code] = FamilyInvite::createFor($me->family, $me);
        AuditLog::record($me->family_id, $me->id, 'invite.created', 'family_invite', $invite->id);
        return response()->json([
            'invite_id' => $invite->id,
            'code' => $code, // shown once; share via WhatsApp or QR
            'expires_at' => $invite->expires_at->toIso8601String(),
        ], 201);
    }

    public function index(Request $request)
    {
        $family = $this->family($request);
        $invites = $family->invites()->whereNull('used_at')->whereNull('revoked_at')
            ->where('expires_at', '>', now())->latest()->get()
            ->map(fn ($i) => ['invite_id' => $i->id, 'expires_at' => $i->expires_at->toIso8601String()]);
        return response()->json(['invites' => $invites]);
    }

    public function destroy(Request $request, int $inviteId)
    {
        $family = $this->family($request);
        $invite = $family->invites()->where('id', $inviteId)->first();
        abort_if($invite === null, 404);
        $invite->update(['revoked_at' => now()]);
        AuditLog::record($family->id, $this->membership($request)->id, 'invite.revoked', 'family_invite', $invite->id);
        return response()->json(['message' => 'Invite cancelled.']);
    }

    /**
     * Code holder can preview the family name + earning members (names only)
     * so a non-earning joiner can select kar taka theke khoroch cholbe.
     */
    public function preview(Request $request)
    {
        $data = $request->validate(['code' => ['required','string','max:40']]);
        $invite = FamilyInvite::findByCode($data['code']);
        if (! $invite || ! $invite->isUsable()) {
            return response()->json(['message' => 'Invite code is invalid or expired.'], 422);
        }
        $family = $invite->family;
        return response()->json([
            'family_name' => $family->name,
            'earning_members' => $family->activeMembers()->where('is_earning', true)->get()
                ->map(fn ($m) => ['member_id' => $m->id, 'name' => $m->display_name,
                                  'relation_label' => $m->relationLabel()]),
        ]);
    }

    /** Send join request. Member stays pending until an active member approves. */
    public function join(Request $request)
    {
        $user = $request->user();
        if ($user->activeMembership() || $user->pendingMembership()) {
            return response()->json(['message' => 'You already belong to a family or have a pending request.'], 422);
        }
        $data = $request->validate([
            'code' => ['required','string','max:40'],
            'relation' => ['required', Rule::in(FamilyMember::RELATIONS)],
            'custom_relation' => ['nullable','string','max:60'],
            'is_earning' => ['required','boolean'],
            'funded_by_member_id' => ['nullable','integer'],
        ]);
        $invite = FamilyInvite::findByCode($data['code']);
        if (! $invite || ! $invite->isUsable()) {
            return response()->json(['message' => 'Invite code is invalid or expired.'], 422);
        }
        $family = $invite->family;
        $fundedById = null;
        if (! $data['is_earning']) {
            $funder = $this->familyMember($family, $data['funded_by_member_id'] ?? null);
            if (! $funder) {
                return response()->json(['message' => 'Select kar taka theke khoroch cholbe (an earning member).'], 422);
            }
            $fundedById = $funder->id;
        }
        $member = FamilyMember::create([
            'family_id' => $family->id,
            'user_id' => $user->id,
            'display_name' => $user->name,
            'relation' => $data['relation'],
            'custom_relation' => $data['custom_relation'] ?? null,
            'is_earning' => $data['is_earning'],
            'funded_by_member_id' => $fundedById,
            'status' => 'pending',
        ]);
        // One-time: the code is consumed by the request itself.
        $invite->update(['used_at' => now(), 'used_by_member_id' => $member->id]);
        AuditLog::record($family->id, $member->id, 'member.join_requested', 'family_member', $member->id);
        return response()->json([
            'message' => 'Join request sent. A family member needs to approve it.',
            'family_name' => $family->name,
        ], 201);
    }

    public function pendingRequests(Request $request)
    {
        $family = $this->family($request);
        $pending = $family->members()->where('status','pending')->with('fundedBy')
            ->orderBy('created_at')->get()->map->toPublicArray();
        return response()->json(['requests' => $pending]);
    }

    public function approve(Request $request, int $memberId)
    {
        $me = $this->membership($request);
        $member = $me->family->members()->where('id', $memberId)->where('status','pending')->first();
        abort_if($member === null, 404);
        $member->update(['status' => 'active', 'joined_at' => now()]);
        AuditLog::record($me->family_id, $me->id, 'member.approved', 'family_member', $member->id);
        return response()->json(['message' => 'Approved.', 'member' => $member->fresh()->load('fundedBy')->toPublicArray()]);
    }

    public function reject(Request $request, int $memberId)
    {
        $me = $this->membership($request);
        $member = $me->family->members()->where('id', $memberId)->where('status','pending')->first();
        abort_if($member === null, 404);
        $member->update(['status' => 'rejected']);
        AuditLog::record($me->family_id, $me->id, 'member.rejected', 'family_member', $member->id);
        return response()->json(['message' => 'Rejected.']);
    }
}
