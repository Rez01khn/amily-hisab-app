<?php
use App\Http\Controllers\Api\V1\AccountController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\BudgetController;
use App\Http\Controllers\Api\V1\CategoryController;
use App\Http\Controllers\Api\V1\DashboardController;
use App\Http\Controllers\Api\V1\FamilyController;
use App\Http\Controllers\Api\V1\InviteController;
use App\Http\Controllers\Api\V1\ReminderController;
use App\Http\Controllers\Api\V1\ReportController;
use App\Http\Controllers\Api\V1\TransactionController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| Family Hisab API v1
|--------------------------------------------------------------------------
| Privacy rules enforced here + in controllers:
| - No user search/directory endpoint exists. Karo ID keu janbe na.
| - Family data is resolved from the token user's active membership.
| - Another family's resources return 404.
*/

Route::prefix('v1')->group(function () {
    // Public auth (rate limited against brute force)
    Route::middleware('throttle:10,1')->group(function () {
        Route::post('auth/register', [AuthController::class, 'register']);
        Route::post('auth/login', [AuthController::class, 'login']);
        Route::post('invites/preview', [InviteController::class, 'preview']);
    });

    Route::middleware('auth:sanctum')->group(function () {
        Route::get('auth/me', [AuthController::class, 'me']);
        Route::patch('auth/profile', [AuthController::class, 'updateProfile']);
        Route::post('auth/logout', [AuthController::class, 'logout']);
        Route::delete('auth/account', [AuthController::class, 'deleteAccount']);

        // Family setup / join
        Route::post('families', [FamilyController::class, 'store']);
        Route::middleware('throttle:10,1')->post('invites/join', [InviteController::class, 'join']);

        // Everything below needs an active family membership (checked server-side).
        Route::get('family', [FamilyController::class, 'show']);
        Route::get('family/members', [FamilyController::class, 'members']);
        Route::patch('family/my-member', [FamilyController::class, 'updateMyMember']);
        Route::post('family/leave', [FamilyController::class, 'leave']);

        Route::post('invites', [InviteController::class, 'store']);
        Route::get('invites', [InviteController::class, 'index']);
        Route::delete('invites/{inviteId}', [InviteController::class, 'destroy'])->whereNumber('inviteId');
        Route::get('join-requests', [InviteController::class, 'pendingRequests']);
        Route::post('join-requests/{memberId}/approve', [InviteController::class, 'approve'])->whereNumber('memberId');
        Route::post('join-requests/{memberId}/reject', [InviteController::class, 'reject'])->whereNumber('memberId');

        Route::get('dashboard', DashboardController::class);

        Route::get('accounts', [AccountController::class, 'index']);
        Route::post('accounts', [AccountController::class, 'store']);
        Route::patch('accounts/{id}', [AccountController::class, 'update'])->whereNumber('id');

        Route::get('categories', [CategoryController::class, 'index']);
        Route::post('categories', [CategoryController::class, 'store']);
        Route::patch('categories/{id}', [CategoryController::class, 'update'])->whereNumber('id');
        Route::delete('categories/{id}', [CategoryController::class, 'destroy'])->whereNumber('id');
        Route::post('categories/{categoryId}/subcategories', [CategoryController::class, 'storeSubcategory'])->whereNumber('categoryId');
        Route::patch('subcategories/{id}', [CategoryController::class, 'updateSubcategory'])->whereNumber('id');
        Route::delete('subcategories/{id}', [CategoryController::class, 'destroySubcategory'])->whereNumber('id');

        Route::get('transactions', [TransactionController::class, 'index']);
        Route::post('transactions', [TransactionController::class, 'store']);
        Route::patch('transactions/{id}', [TransactionController::class, 'update'])->whereNumber('id');
        Route::delete('transactions/{id}', [TransactionController::class, 'destroy'])->whereNumber('id');

        Route::get('budgets', [BudgetController::class, 'index']);
        Route::post('budgets', [BudgetController::class, 'store']);
        Route::delete('budgets/{id}', [BudgetController::class, 'destroy'])->whereNumber('id');

        Route::get('reminders', [ReminderController::class, 'index']);
        Route::get('reminders/due', [ReminderController::class, 'due']);
        Route::post('reminders', [ReminderController::class, 'store']);
        Route::patch('reminders/{id}', [ReminderController::class, 'update'])->whereNumber('id');
        Route::delete('reminders/{id}', [ReminderController::class, 'destroy'])->whereNumber('id');

        Route::get('reports/categories', [ReportController::class, 'categories']);
        Route::get('reports/members', [ReportController::class, 'members']);
        Route::get('reports/compare', [ReportController::class, 'compare']);
        Route::get('reports/analytics', [ReportController::class, 'analytics']);
        Route::get('reports/export.csv', [ReportController::class, 'exportCsv']);
    });
});
