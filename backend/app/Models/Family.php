<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;

class Family extends Model
{
    protected $fillable = ['name', 'currency'];
    public function members() { return $this->hasMany(FamilyMember::class); }
    public function activeMembers() { return $this->members()->where('status', 'active'); }
    public function accounts() { return $this->hasMany(Account::class); }
    public function categories() { return $this->hasMany(Category::class); }
    public function transactions() { return $this->hasMany(Transaction::class); }
    public function budgets() { return $this->hasMany(Budget::class); }
    public function reminders() { return $this->hasMany(Reminder::class); }
    public function invites() { return $this->hasMany(FamilyInvite::class); }
}
