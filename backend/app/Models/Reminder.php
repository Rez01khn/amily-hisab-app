<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class Reminder extends Model
{
    protected $fillable = ['family_id','title','amount_paisa','category_id','due_day','remind_days_before','is_active','last_paid_for'];
    protected $casts = ['amount_paisa'=>'integer','is_active'=>'boolean','last_paid_for'=>'date:Y-m-d'];
    public function category() { return $this->belongsTo(Category::class); }

    /** Next due date (this month if not passed, otherwise next month). */
    public function nextDueDate(): \Carbon\Carbon
    {
        $today = now()->startOfDay();
        $due = $today->copy()->day(min($this->due_day, $today->daysInMonth));
        if ($due->lt($today)) {
            $next = $today->copy()->addMonthNoOverflow();
            $due = $next->day(min($this->due_day, $next->daysInMonth));
        }
        return $due;
    }
}
