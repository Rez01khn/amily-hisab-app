<?php
namespace Tests\Feature;
use App\Models\User;
use Database\Seeders\CategorySeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

abstract class FamilyHisabTestCase extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(CategorySeeder::class);
    }

    /** Register a user and create their family. Returns [User, token, memberId]. */
    protected function userWithFamily(string $name, string $email, string $relation = 'husband', bool $earning = true): array
    {
        $res = $this->postJson('/api/v1/auth/register', [
            'name' => $name, 'email' => $email,
            'password' => 'password123', 'password_confirmation' => 'password123',
        ])->assertCreated();
        $token = $res->json('token');
        $fam = $this->withToken($token)->postJson('/api/v1/families', [
            'family_name' => $name.' Family', 'relation' => $relation, 'is_earning' => $earning,
        ])->assertCreated();
        return [User::where('email', $email)->first(), $token, $fam->json('my_member.member_id')];
    }

    protected function firstAccountId(string $token): int
    {
        return $this->withToken($token)->getJson('/api/v1/accounts')->assertOk()
            ->json('accounts.0.id');
    }
}
