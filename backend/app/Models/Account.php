<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;

class Account extends Model
{
    public const TYPES = ['bank','bkash','nagad','cash','card'];
    protected $fillable = ['family_id','owner_member_id','name','type','opening_balance_paisa','is_active'];
    protected $casts = ['opening_balance_paisa' => 'integer', 'is_active' => 'boolean'];
    public function family() { return $this->belongsTo(Family::class); }
    public function owner() { return $this->belongsTo(FamilyMember::class, 'owner_member_id'); }

    /** Balance computed from the ledger, never stored. */
    public function balancePaisa(): int
    {
        $tx = Transaction::where('family_id', $this->family_id);
        $income   = (clone $tx)->where('type','income')->where('account_id',$this->id)->sum('amount_paisa');
        $expense  = (clone $tx)->where('type','expense')->where('account_id',$this->id)->sum('amount_paisa');
        $savings  = (clone $tx)->where('type','savings')->where('account_id',$this->id)->sum('amount_paisa');
        $adjust   = (clone $tx)->where('type','adjustment')->where('account_id',$this->id)->sum('amount_paisa');
        $in       = (clone $tx)->where('type','transfer')->where('to_account_id',$this->id)->sum('amount_paisa');
        $out      = (clone $tx)->where('type','transfer')->where('from_account_id',$this->id)->sum('amount_paisa');
        return (int) $this->opening_balance_paisa + (int)$income - (int)$expense - (int)$savings
             + (int)$adjust + (int)$in - (int)$out;
    }

    public function toPublicArray(): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'type' => $this->type,
            'owner_member_id' => $this->owner_member_id,
            'owner_name' => $this->owner?->display_name,
            'opening_balance_paisa' => (int) $this->opening_balance_paisa,
            'balance_paisa' => $this->balancePaisa(),
            'is_active' => (bool) $this->is_active,
        ];
    }
}
