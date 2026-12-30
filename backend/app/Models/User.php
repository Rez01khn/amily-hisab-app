<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    protected $fillable = ['name', 'email', 'password'];
    protected $hidden = ['password', 'remember_token'];

    protected function casts(): array
    {
        return ['email_verified_at' => 'datetime', 'password' => 'hashed'];
    }

    public function memberships()
    {
        return $this->hasMany(FamilyMember::class);
    }

    /** The user's active family membership, if any (V1: one family per user). */
    public function activeMembership(): ?FamilyMember
    {
        return $this->memberships()->where('status', 'active')->with('family')->first();
    }

    public function pendingMembership(): ?FamilyMember
    {
        return $this->memberships()->where('status', 'pending')->with('family')->first();
    }
}
