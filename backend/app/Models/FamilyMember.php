<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;

class FamilyMember extends Model
{
    public const RELATIONS = ['father','mother','husband','wife','son','daughter','brother','sister','other'];

    protected $fillable = [
        'family_id', 'user_id', 'display_name', 'relation', 'custom_relation',
        'is_earning', 'funded_by_member_id', 'status', 'joined_at', 'left_at',
    ];
    protected $casts = ['is_earning' => 'boolean', 'joined_at' => 'datetime', 'left_at' => 'datetime'];
    // Never expose the login identity of a member to anyone.
    protected $hidden = ['user_id'];

    public function family() { return $this->belongsTo(Family::class); }
    public function user() { return $this->belongsTo(User::class); }
    public function fundedBy() { return $this->belongsTo(FamilyMember::class, 'funded_by_member_id'); }

    public function relationLabel(): string
    {
        return $this->relation === 'other' && $this->custom_relation
            ? $this->custom_relation
            : ucfirst($this->relation);
    }

    /** Public shape shown to family members: name + relation + earning only. */
    public function toPublicArray(): array
    {
        return [
            'member_id' => $this->id,
            'name' => $this->display_name,
            'relation' => $this->relation,
            'relation_label' => $this->relationLabel(),
            'is_earning' => (bool) $this->is_earning,
            'funded_by_member_id' => $this->funded_by_member_id,
            'funded_by_name' => $this->fundedBy?->display_name,
            'status' => $this->status,
        ];
    }
}
