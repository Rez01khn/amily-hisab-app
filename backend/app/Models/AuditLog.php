<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class AuditLog extends Model
{
    protected $fillable = ['family_id','actor_member_id','action','subject_type','subject_id','meta'];
    protected $casts = ['meta' => 'array'];

    public static function record(?int $familyId, ?int $actorMemberId, string $action, ?string $subjectType = null, ?int $subjectId = null, array $meta = []): void
    {
        static::create([
            'family_id' => $familyId, 'actor_member_id' => $actorMemberId, 'action' => $action,
            'subject_type' => $subjectType, 'subject_id' => $subjectId, 'meta' => $meta ?: null,
        ]);
    }
}
