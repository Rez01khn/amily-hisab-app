<?php
namespace App\Http\Controllers\Api\V1;
use App\Http\Controllers\Api\V1\Concerns\ResolvesFamily;
use App\Http\Controllers\Controller;
use App\Models\Reminder;
use Illuminate\Http\Request;

class ReminderController extends Controller
{
    use ResolvesFamily;

    public function index(Request $request)
    {
        $family = $this->family($request);
        $reminders = $family->reminders()->where('is_active', true)->with('category')
            ->orderBy('due_day')->get()->map(fn ($r) => $this->present($r));
        return response()->json(['reminders' => $reminders]);
    }

    /** Reminders due within their remind window (for the app + scheduler). */
    public function due(Request $request)
    {
        $family = $this->family($request);
        $due = $family->reminders()->where('is_active', true)->with('category')->get()
            ->filter(function ($r) {
                $next = $r->nextDueDate();
                $paidThisCycle = $r->last_paid_for
                    && $r->last_paid_for->format('Y-m') === $next->format('Y-m');
                return ! $paidThisCycle
                    && now()->startOfDay()->diffInDays($next, false) <= $r->remind_days_before;
            })
            ->map(fn ($r) => $this->present($r))->values();
        return response()->json(['due' => $due]);
    }

    public function store(Request $request)
    {
        $family = $this->family($request);
        $data = $request->validate([
            'title' => ['required','string','max:120'],
            'amount_paisa' => ['nullable','integer','min:1'],
            'category_id' => ['nullable','integer'],
            'due_day' => ['required','integer','min:1','max:31'],
            'remind_days_before' => ['nullable','integer','min:0','max:15'],
        ]);
        $reminder = Reminder::create($data + ['family_id' => $family->id]);
        return response()->json(['reminder' => $this->present($reminder->load('category'))], 201);
    }

    public function update(Request $request, int $id)
    {
        $family = $this->family($request);
        $reminder = $family->reminders()->where('id', $id)->first();
        abort_if($reminder === null, 404);
        $data = $request->validate([
            'title' => ['sometimes','string','max:120'],
            'amount_paisa' => ['nullable','integer','min:1'],
            'category_id' => ['nullable','integer'],
            'due_day' => ['sometimes','integer','min:1','max:31'],
            'remind_days_before' => ['nullable','integer','min:0','max:15'],
            'is_active' => ['sometimes','boolean'],
            'mark_paid' => ['sometimes','boolean'],
        ]);
        if (! empty($data['mark_paid'])) {
            $data['last_paid_for'] = $reminder->nextDueDate()->startOfMonth()->toDateString();
        }
        unset($data['mark_paid']);
        $reminder->update($data);
        return response()->json(['reminder' => $this->present($reminder->fresh()->load('category'))]);
    }

    public function destroy(Request $request, int $id)
    {
        $family = $this->family($request);
        $reminder = $family->reminders()->where('id', $id)->first();
        abort_if($reminder === null, 404);
        $reminder->delete();
        return response()->json(['message' => 'Reminder deleted.']);
    }

    private function present(Reminder $r): array
    {
        $next = $r->nextDueDate();
        return [
            'id' => $r->id, 'title' => $r->title,
            'amount_paisa' => $r->amount_paisa !== null ? (int)$r->amount_paisa : null,
            'category_id' => $r->category_id, 'category_name' => $r->category?->name,
            'due_day' => $r->due_day, 'remind_days_before' => $r->remind_days_before,
            'next_due_date' => $next->toDateString(),
            'days_left' => (int) now()->startOfDay()->diffInDays($next, false),
            'is_active' => (bool) $r->is_active,
        ];
    }
}
