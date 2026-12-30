<?php
namespace App\Console\Commands;
use App\Models\Reminder;
use Illuminate\Console\Command;

/**
 * Daily scheduler stub: finds reminders inside their remind window.
 * TODO when Firebase is configured: send FCM push to each active member's
 * device tokens here (add device_tokens table + firebase/php-jwt or Kreait).
 * Until then the app shows due reminders from GET /reminders/due.
 */
class SendDueReminders extends Command
{
    protected $signature = 'reminders:send-due';
    protected $description = 'Notify family members about due bhara/bill/EMI/DPS reminders';

    public function handle(): int
    {
        $due = Reminder::where('is_active', true)->with('family.activeMembers')->get()
            ->filter(function ($r) {
                $next = $r->nextDueDate();
                $paid = $r->last_paid_for && $r->last_paid_for->format('Y-m') === $next->format('Y-m');
                return ! $paid && now()->startOfDay()->diffInDays($next, false) <= $r->remind_days_before
                    && now()->startOfDay()->diffInDays($next, false) >= 0;
            });
        foreach ($due as $reminder) {
            $this->info("Due: [{$reminder->family->name}] {$reminder->title} on {$reminder->nextDueDate()->toDateString()}");
            // FCM push goes here.
        }
        $this->info("{$due->count()} due reminder(s).");
        return self::SUCCESS;
    }
}
