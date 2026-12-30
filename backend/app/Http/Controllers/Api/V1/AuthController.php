<?php
namespace App\Http\Controllers\Api\V1;
use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rules\Password;

class AuthController extends Controller
{
    public function register(Request $request)
    {
        $data = $request->validate([
            'name' => ['required','string','max:100'],
            'email' => ['required','email','max:190','unique:users,email'],
            'password' => ['required','confirmed', Password::min(8)],
        ]);
        $user = User::create($data);
        $token = $user->createToken('mobile')->plainTextToken;
        return response()->json(['token' => $token, 'user' => $this->userPayload($user)], 201);
    }

    public function login(Request $request)
    {
        $data = $request->validate([
            'email' => ['required','email'],
            'password' => ['required','string'],
        ]);
        $user = User::where('email', $data['email'])->first();
        if (! $user || ! Hash::check($data['password'], $user->password)) {
            return response()->json(['message' => 'Email or password is incorrect.'], 422);
        }
        $token = $user->createToken('mobile')->plainTextToken;
        return response()->json(['token' => $token, 'user' => $this->userPayload($user)]);
    }

    public function me(Request $request)
    {
        return response()->json(['user' => $this->userPayload($request->user())]);
    }

    public function updateProfile(Request $request)
    {
        $data = $request->validate(['name' => ['required','string','max:100']]);
        $user = $request->user();
        $user->update(['name' => $data['name']]);
        // Registered name is what the family sees; keep the snapshot in sync.
        $user->memberships()->update(['display_name' => $data['name']]);
        return response()->json(['user' => $this->userPayload($user->fresh())]);
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()?->delete();
        return response()->json(['message' => 'Logged out.']);
    }

    /** Play Store requirement: user can delete the account from the app. */
    public function deleteAccount(Request $request)
    {
        $request->validate(['password' => ['required','string']]);
        $user = $request->user();
        if (! Hash::check($request->input('password'), $user->password)) {
            return response()->json(['message' => 'Password is incorrect.'], 422);
        }
        $member = $user->activeMembership() ?? $user->pendingMembership();
        if ($member) {
            AuditLog::record($member->family_id, $member->id, 'member.account_deleted', 'family_member', $member->id);
            // History stays with the name snapshot; access ends immediately.
            $member->update(['status' => 'left', 'left_at' => now()]);
        }
        $user->tokens()->delete();
        $user->delete();
        return response()->json(['message' => 'Account deleted.']);
    }

    private function userPayload(User $user): array
    {
        $active = $user->activeMembership();
        $pending = $active ? null : $user->pendingMembership();
        return [
            'name' => $user->name,
            'email' => $user->email, // only ever returned to the user themself
            'family' => $active ? [
                'id' => $active->family_id,
                'name' => $active->family->name,
                'currency' => $active->family->currency,
                'my_member' => $active->load('fundedBy')->toPublicArray(),
            ] : null,
            'pending_family_name' => $pending?->family?->name,
        ];
    }
}
