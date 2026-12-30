<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Family Hisab core schema.
 * Money rule: every amount is integer paisa (amount_paisa). Never float.
 * Privacy rule: family_members.display_name is a snapshot of the registered
 * name; email/phone/user id are never exposed to other members.
 * No admin role: all active members are equal.
 */
return new class extends Migration {
    public function up(): void
    {
        Schema::create('families', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('currency', 3)->default('BDT');
            $table->timestamps();
        });

        Schema::create('family_members', function (Blueprint $table) {
            $table->id();
            $table->foreignId('family_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('display_name');
            // father|mother|husband|wife|son|daughter|brother|sister|other
            $table->string('relation', 30);
            $table->string('custom_relation')->nullable();
            $table->boolean('is_earning')->default(true);
            // Non-earning member: kar taka theke khoroch chole (family_members.id)
            $table->foreignId('funded_by_member_id')->nullable()->constrained('family_members')->nullOnDelete();
            // pending|active|rejected|left
            $table->string('status', 20)->default('pending')->index();
            $table->timestamp('joined_at')->nullable();
            $table->timestamp('left_at')->nullable();
            $table->timestamps();
            $table->index(['family_id', 'status']);
        });

        Schema::create('family_invites', function (Blueprint $table) {
            $table->id();
            $table->foreignId('family_id')->constrained()->cascadeOnDelete();
            $table->foreignId('created_by_member_id')->constrained('family_members')->cascadeOnDelete();
            $table->string('code_hash', 64)->unique(); // sha256 of the code, code itself never stored
            $table->timestamp('expires_at');
            $table->timestamp('used_at')->nullable();
            $table->foreignId('used_by_member_id')->nullable()->constrained('family_members')->nullOnDelete();
            $table->timestamp('revoked_at')->nullable();
            $table->timestamps();
        });

        Schema::create('accounts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('family_id')->constrained()->cascadeOnDelete();
            $table->foreignId('owner_member_id')->nullable()->constrained('family_members')->nullOnDelete();
            $table->string('name'); // e.g. "Rezwan Bank", "Wife bKash", "Cash"
            $table->string('type', 20); // bank|bkash|nagad|cash|card
            $table->bigInteger('opening_balance_paisa')->default(0);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::create('categories', function (Blueprint $table) {
            $table->id();
            $table->foreignId('family_id')->nullable()->constrained()->cascadeOnDelete(); // null = system default
            $table->string('name');
            $table->string('name_bn')->nullable();
            $table->string('icon')->nullable();
            $table->boolean('is_system')->default(false);
            $table->timestamps();
            $table->index(['family_id']);
        });

        Schema::create('transactions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('family_id')->constrained()->cascadeOnDelete();
            $table->string('client_uuid', 64); // idempotency key from the app
            // income|expense|transfer|savings|adjustment
            $table->string('type', 20)->index();
            $table->bigInteger('amount_paisa'); // integer paisa; signed only for adjustment
            $table->foreignId('category_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignId('account_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignId('from_account_id')->nullable()->constrained('accounts')->nullOnDelete();
            $table->foreignId('to_account_id')->nullable()->constrained('accounts')->nullOnDelete();
            $table->foreignId('spent_by_member_id')->nullable()->constrained('family_members')->nullOnDelete();
            $table->foreignId('funded_by_member_id')->nullable()->constrained('family_members')->nullOnDelete();
            $table->foreignId('created_by_member_id')->nullable()->constrained('family_members')->nullOnDelete();
            $table->string('payee')->nullable();   // kothay / kake dilo
            $table->string('source', 30)->nullable(); // salary|bonus|extra|other (income)
            $table->string('note')->nullable();    // ki jonno
            $table->string('scope', 20)->default('shared'); // shared|personal
            $table->date('transaction_date')->index();
            $table->softDeletes();
            $table->timestamps();
            $table->unique(['family_id', 'client_uuid']);
            $table->index(['family_id', 'transaction_date']);
        });

        Schema::create('budgets', function (Blueprint $table) {
            $table->id();
            $table->foreignId('family_id')->constrained()->cascadeOnDelete();
            $table->foreignId('category_id')->constrained()->cascadeOnDelete();
            $table->unsignedBigInteger('monthly_limit_paisa');
            $table->timestamps();
            $table->unique(['family_id', 'category_id']);
        });

        Schema::create('reminders', function (Blueprint $table) {
            $table->id();
            $table->foreignId('family_id')->constrained()->cascadeOnDelete();
            $table->string('title'); // Basa bhara, Bill, EMI, DPS...
            $table->unsignedBigInteger('amount_paisa')->nullable();
            $table->foreignId('category_id')->nullable()->constrained()->nullOnDelete();
            $table->unsignedTinyInteger('due_day'); // 1-31, every month
            $table->unsignedTinyInteger('remind_days_before')->default(2);
            $table->boolean('is_active')->default(true);
            $table->date('last_paid_for')->nullable(); // first day of month it was paid for
            $table->timestamps();
        });

        Schema::create('audit_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('family_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignId('actor_member_id')->nullable()->constrained('family_members')->nullOnDelete();
            $table->string('action', 60)->index();
            $table->string('subject_type')->nullable();
            $table->unsignedBigInteger('subject_id')->nullable();
            $table->json('meta')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('audit_logs');
        Schema::dropIfExists('reminders');
        Schema::dropIfExists('budgets');
        Schema::dropIfExists('transactions');
        Schema::dropIfExists('categories');
        Schema::dropIfExists('accounts');
        Schema::dropIfExists('family_invites');
        Schema::dropIfExists('family_members');
        Schema::dropIfExists('families');
    }
};
