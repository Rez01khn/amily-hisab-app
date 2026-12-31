<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('categories', function (Blueprint $table) {
            $table->string('color', 20)->nullable()->after('icon');
            $table->boolean('is_active')->default(true)->after('is_system');
            $table->boolean('is_archived')->default(false)->after('is_active');
            $table->integer('sort_order')->default(0)->after('is_archived');
        });

        Schema::create('subcategories', function (Blueprint $table) {
            $table->id();
            $table->foreignId('family_id')->nullable()->constrained()->cascadeOnDelete();
            $table->foreignId('category_id')->constrained('categories')->cascadeOnDelete();
            $table->string('name');
            $table->string('name_bn')->nullable();
            $table->string('icon')->nullable();
            $table->boolean('is_system')->default(false);
            $table->boolean('is_active')->default(true);
            $table->boolean('is_archived')->default(false);
            $table->timestamps();
            $table->index(['category_id', 'family_id']);
        });

        Schema::table('transactions', function (Blueprint $table) {
            $table->foreignId('subcategory_id')->nullable()->after('category_id')
                ->constrained('subcategories')->nullOnDelete();
            $table->boolean('is_shopping')->default(false)->after('scope');
            $table->string('receipt_path')->nullable()->after('is_shopping');
        });

        Schema::create('transaction_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('family_id')->constrained()->cascadeOnDelete();
            $table->foreignId('transaction_id')->constrained('transactions')->cascadeOnDelete();
            $table->string('item_name', 160);
            $table->foreignId('category_id')->nullable()->constrained('categories')->nullOnDelete();
            $table->foreignId('subcategory_id')->nullable()->constrained('subcategories')->nullOnDelete();
            $table->decimal('quantity', 10, 3)->default(1);
            $table->string('unit', 32)->nullable();
            $table->bigInteger('unit_price_paisa')->default(0);
            $table->bigInteger('total_price_paisa')->default(0);
            $table->timestamps();
            $table->index(['family_id', 'category_id']);
            $table->index(['transaction_id']);
            $table->index(['item_name']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('transaction_items');

        Schema::table('transactions', function (Blueprint $table) {
            $table->dropConstrainedForeignId('subcategory_id');
            $table->dropColumn(['is_shopping', 'receipt_path']);
        });

        Schema::dropIfExists('subcategories');

        Schema::table('categories', function (Blueprint $table) {
            $table->dropColumn(['color', 'is_active', 'is_archived', 'sort_order']);
        });
    }
};
