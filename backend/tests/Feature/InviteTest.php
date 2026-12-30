<?php
namespace Tests\Feature;
use App\Models\FamilyInvite;

class InviteTest extends FamilyHisabTestCase
{
    public function test_invite_is_one_time_and_join_needs_approval(): void
    {
        [, $tokenHusband, $husbandId] = $this->userWithFamily('Hasan', 'hasan@test.com', 'husband', true);

        $code = $this->withToken($tokenHusband)->postJson('/api/v1/invites')
            ->assertCreated()->json('code');

        // Wife registers and requests to join as non-earning, funded by husband.
        $wife = $this->postJson('/api/v1/auth/register', [
            'name' => 'Mita', 'email' => 'mita@test.com',
            'password' => 'password123', 'password_confirmation' => 'password123',
        ])->assertCreated();
        $tokenWife = $wife->json('token');

        $this->withToken($tokenWife)->postJson('/api/v1/invites/join', [
            'code' => $code, 'relation' => 'wife', 'is_earning' => false,
            'funded_by_member_id' => $husbandId,
        ])->assertCreated();

        // Pending: no family data yet.
        $this->withToken($tokenWife)->getJson('/api/v1/dashboard')->assertNotFound();

        // Same code cannot be used again.
        $other = $this->postJson('/api/v1/auth/register', [
            'name' => 'Rina', 'email' => 'rina@test.com',
            'password' => 'password123', 'password_confirmation' => 'password123',
        ])->assertCreated();
        $this->withToken($other->json('token'))->postJson('/api/v1/invites/join', [
            'code' => $code, 'relation' => 'sister', 'is_earning' => true,
        ])->assertUnprocessable();

        // Any active member approves; then wife can see the family hisab.
        $requests = $this->withToken($tokenHusband)->getJson('/api/v1/join-requests')
            ->assertOk()->json('requests');
        $this->assertCount(1, $requests);
        $this->assertSame('Mita', $requests[0]['name']);
        $this->withToken($tokenHusband)
            ->postJson("/api/v1/join-requests/{$requests[0]['member_id']}/approve")->assertOk();
        $this->withToken($tokenWife)->getJson('/api/v1/dashboard')->assertOk();
    }

    public function test_expired_invite_is_rejected(): void
    {
        [, $token] = $this->userWithFamily('Karim', 'karim@test.com');
        $code = $this->withToken($token)->postJson('/api/v1/invites')->assertCreated()->json('code');
        FamilyInvite::query()->update(['expires_at' => now()->subHour()]);

        $joiner = $this->postJson('/api/v1/auth/register', [
            'name' => 'Sumi', 'email' => 'sumi@test.com',
            'password' => 'password123', 'password_confirmation' => 'password123',
        ])->assertCreated();
        $this->withToken($joiner->json('token'))->postJson('/api/v1/invites/join', [
            'code' => $code, 'relation' => 'wife', 'is_earning' => true,
        ])->assertUnprocessable();
    }
}
