<?php
use Illuminate\Support\Facades\Schedule;
// Daily: check due reminders (bhara/bill/EMI/DPS) and notify members.
// Wire FCM push inside the command when Firebase credentials are added.
Schedule::command('reminders:send-due')->dailyAt('08:00');
