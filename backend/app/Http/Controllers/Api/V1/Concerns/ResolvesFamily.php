<?php
namespace App\Http\Controllers\Api\V1\Concerns;
use App\Models\Family;
use App\Models\FamilyMember;
use Illuminate\Http\Request;

/**
 * Security core: the family is resolved from the authenticated user's
 * active membership on the server. A client-supplied family_id is never
 * trusted. Resources of another family are simply not found (404).
 */
trait ResolvesFamily
{
    protected function membership(Request $request): FamilyMember
    {
        $member = $request->user()->activeMembership();
        abort_if($member === null, 404, 'No active family membership.');
        return $member;
    }

    protected function family(Request $request): Family
    {
        return $this->membership($request)->family;
    }

    /** Validate that a member id belongs to this family and is active. */
    protected function familyMember(Family $family, ?int $memberId): ?FamilyMember
    {
        if ($memberId === null) return null;
        return $family->members()->where('id', $memberId)->where('status', 'active')->first();
    }
}
