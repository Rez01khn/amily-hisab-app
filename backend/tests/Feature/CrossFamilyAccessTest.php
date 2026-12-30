<?php
namespace Tests\Feature;

class CrossFamilyAccessTest extends FamilyHisabTestCase
{
    public function test_other_family_data_is_not_visible_or_touchable(): void
    {
        [, $tokenA, $memberA] = $this->userWithFamily('Arif', 'arif@test.com');
        [, $tokenB] = $this->userWithFamily('Babul', 'babul@test.com');
        $accountA = $this->firstAccountId($tokenA);

        $tx = $this->withToken($tokenA)->postJson('/api/v1/transactions', [
            'client_uuid' => 'uuid-a-1', 'type' => 'income', 'amount_paisa' => 6000000,
            'account_id' => $accountA, 'spent_by_member_id' => $memberA,
            'source' => 'salary', 'transaction_date' => now()->toDateString(),
        ])->assertCreated();
        $txId = $tx->json('transaction.id');

        // B sees only B's (empty) hisab, never A's.
        $this->withToken($tokenB)->getJson('/api/v1/transactions')
            ->assertOk()->assertJsonPath('total', 0);
        $this->withToken($tokenB)->getJson('/api/v1/dashboard')
            ->assertOk()->assertJsonPath('summary.income_paisa', 0);

        // Guessing A's transaction id gives 404, nothing leaked, nothing changed.
        $this->withToken($tokenB)->patchJson("/api/v1/transactions/{$txId}", ['amount_paisa' => 1])
            ->assertNotFound();
        $this->withToken($tokenB)->deleteJson("/api/v1/transactions/{$txId}")->assertNotFound();

        // Member list never exposes email / user id.
        $members = $this->withToken($tokenA)->getJson('/api/v1/family/members')->assertOk()->json('members');
        $this->assertArrayNotHasKey('email', $members[0]);
        $this->assertArrayNotHasKey('user_id', $members[0]);
    }
}
