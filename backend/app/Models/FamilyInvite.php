<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Str;

class FamilyInvite extends Model
{
    protected $fillable = ['family_id','created_by_member_id','code_hash','expires_at','used_at','used_by_member_id','revoked_at'];
    protected $casts = ['expires_at' => 'datetime', 'used_at' => 'datetime', 'revoked_at' => 'datetime'];
    protected $hidden = ['code_hash'];

    public function family() { return $this->belongsTo(Family::class); }

    /** Create an invite and return [invite, plainCode]. Plain code is shown once. */
    public static function createFor(Family $family, FamilyMember $creator): array
    {
        $code = strtoupper(Str::random(4).'-'.Str::random(4).'-'.Str::random(4));
        $invite = static::create([
            'family_id' => $family->id,
            'created_by_member_id' => $creator->id,
            'code_hash' => hash('sha256', strtoupper(str_replace('-', '', $code))),
            'expires_at' => now()->addHours(24),
        ]);
        return [$invite, $code];
    }

    public static function findByCode(string $code): ?self
    {
        $hash = hash('sha256', strtoupper(str_replace(['-', ' '], '', trim($code))));
        return static::where('code_hash', $hash)->first();
    }

    public function isUsable(): bool
    {
        return $this->used_at === null && $this->revoked_at === null && $this->expires_at->isFuture();
    }
}
