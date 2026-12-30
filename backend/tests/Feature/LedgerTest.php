<?php
namespace Tests\Feature;

class LedgerTest extends FamilyHisabTestCase
{
    public function test_non_earning_expense_defaults_funded_by_and_transfer_keeps_total(): void
    {
        [, $tokenH, $husbandId] = $this->userWithFamily('Hasan', 'h@test.com', 'husband', true);
        $cashH = $this->firstAccountId($tokenH);

        // Husband salary 60,000 taka = 6,000,000 paisa.
        $this->withToken($tokenH)->postJson('/api/v1/transactions', [
            'client_uuid' => 'salary-1', 'type' => 'income', 'amount_paisa' => 6000000,
            'account_id' => $cashH, 'spent_by_member_id' => $husbandId,
            'source' => 'salary', 'transaction_date' => now()->toDateString(),
        ])->assertCreated();

        // Wife joins as non-earning, funded by husband.
        $code = $this->withToken($tokenH)->postJson('/api/v1/invites')->assertCreated()->json('code');
        $wife = $this->postJson('/api/v1/auth/register', [
            'name' => 'Mita', 'email' => 'm@test.com',
            'password' => 'password123', 'password_confirmation' => 'password123',
        ])->assertCreated();
        $tokenW = $wife->json('token');
        $this->withToken($tokenW)->postJson('/api/v1/invites/join', [
            'code' => $code, 'relation' => 'wife', 'is_earning' => false,
            'funded_by_member_id' => $husbandId,
        ])->assertCreated();
        $req = $this->withToken($tokenH)->getJson('/api/v1/join-requests')->json('requests.0');
        $this->withToken($tokenH)->postJson("/api/v1/join-requests/{$req['member_id']}/approve")->assertOk();
        $wifeId = $req['member_id'];

        // Wife bazar 1,250.50 taka; funded_by omitted -> defaults to husband.
        $bazar = $this->withToken($tokenW)->postJson('/api/v1/transactions', [
            'client_uuid' => 'bazar-1', 'type' => 'expense', 'amount_paisa' => 125050,
            'account_id' => $cashH, 'spent_by_member_id' => $wifeId,
            'payee' => 'Swapno', 'note' => 'Soptaher bazar',
            'transaction_date' => now()->toDateString(),
        ])->assertCreated();
        $this->assertSame($wifeId, $bazar->json('transaction.spent_by_member_id'));
        $this->assertSame($husbandId, $bazar->json('transaction.funded_by_member_id'));
        $this->assertSame(125050, $bazar->json('transaction.amount_paisa')); // integer paisa

        // Retry with same client_uuid does not double the entry.
        $this->withToken($tokenW)->postJson('/api/v1/transactions', [
            'client_uuid' => 'bazar-1', 'type' => 'expense', 'amount_paisa' => 125050,
            'account_id' => $cashH, 'spent_by_member_id' => $wifeId,
            'transaction_date' => now()->toDateString(),
        ])->assertOk()->assertJsonPath('duplicate', true);

        // Hat-khoroch transfer husband cash -> wife bkash: family total unchanged.
        $bkashW = $this->withToken($tokenW)->postJson('/api/v1/accounts', [
            'name' => 'Mita bKash', 'type' => 'bkash', 'owner_member_id' => $wifeId,
        ])->assertCreated()->json('account.id');
        $before = $this->withToken($tokenH)->getJson('/api/v1/dashboard')->json('summary.remaining_paisa');
        $this->withToken($tokenH)->postJson('/api/v1/transactions', [
            'client_uuid' => 'hat-1', 'type' => 'transfer', 'amount_paisa' => 500000,
            'from_account_id' => $cashH, 'to_account_id' => $bkashW,
            'spent_by_member_id' => $husbandId, 'transaction_date' => now()->toDateString(),
        ])->assertCreated();
        $after = $this->withToken($tokenH)->getJson('/api/v1/dashboard')->json('summary.remaining_paisa');
        $this->assertSame($before, $after);
        $this->assertSame(6000000 - 125050, $after);
    }
}
