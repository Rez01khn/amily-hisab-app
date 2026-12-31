<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Api\V1\Concerns\ResolvesFamily;
use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\Subcategory;
use App\Models\Transaction;
use App\Models\TransactionItem;
use Illuminate\Http\Request;

class CategoryController extends Controller
{
    use ResolvesFamily;

    public function index(Request $request)
    {
        $family = $this->family($request);
        $includeArchived = $request->boolean('include_archived', false);

        $q = Category::where(fn ($w) => $w->whereNull('family_id')->orWhere('family_id', $family->id))
            ->with(['subcategories' => function ($sq) use ($family, $includeArchived) {
                $sq->where(fn ($w) => $w->whereNull('family_id')->orWhere('family_id', $family->id));
                if (! $includeArchived) {
                    $sq->where('is_archived', false);
                }
                $sq->orderBy('id');
            }]);

        if (! $includeArchived) {
            $q->where('is_archived', false);
        }

        $categories = $q->orderBy('sort_order')
            ->orderByDesc('is_system')
            ->orderBy('id')
            ->get()
            ->map(fn (Category $c) => $c->toPublicArray($family->id));

        return response()->json(['categories' => $categories]);
    }

    public function store(Request $request)
    {
        $family = $this->family($request);
        $data = $request->validate([
            'name' => ['required', 'string', 'max:80'],
            'name_bn' => ['nullable', 'string', 'max:80'],
            'icon' => ['nullable', 'string', 'max:40'],
            'color' => ['nullable', 'string', 'max:20'],
        ]);

        $category = Category::create($data + [
            'family_id' => $family->id,
            'is_system' => false,
            'is_active' => true,
            'is_archived' => false,
            'sort_order' => 99,
        ]);

        return response()->json([
            'category' => $category->load('subcategories')->toPublicArray($family->id),
        ], 201);
    }

    public function update(Request $request, int $id)
    {
        $family = $this->family($request);
        $category = $family->categories()->where('id', $id)->first();
        abort_if($category === null, 404);

        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:80'],
            'name_bn' => ['nullable', 'string', 'max:80'],
            'icon' => ['nullable', 'string', 'max:40'],
            'color' => ['nullable', 'string', 'max:20'],
            'is_active' => ['sometimes', 'boolean'],
            'is_archived' => ['sometimes', 'boolean'],
        ]);

        $category->update($data);

        return response()->json([
            'category' => $category->fresh()->load('subcategories')->toPublicArray($family->id),
        ]);
    }

    public function destroy(Request $request, int $id)
    {
        $family = $this->family($request);
        $category = $family->categories()->where('id', $id)->first();
        abort_if($category === null, 404);

        $isUsed = Transaction::where('family_id', $family->id)->where('category_id', $id)->exists()
            || TransactionItem::where('family_id', $family->id)->where('category_id', $id)->exists();

        if ($isUsed) {
            $category->update(['is_archived' => true, 'is_active' => false]);
            return response()->json([
                'archived' => true,
                'message' => 'Category has existing transactions, so it was archived instead of deleted.',
            ]);
        }

        $category->delete();
        return response()->json(['archived' => false, 'message' => 'Category deleted.']);
    }

    public function storeSubcategory(Request $request, int $categoryId)
    {
        $family = $this->family($request);
        $category = Category::where('id', $categoryId)
            ->where(fn ($w) => $w->whereNull('family_id')->orWhere('family_id', $family->id))
            ->first();
        abort_if($category === null, 404);

        $data = $request->validate([
            'name' => ['required', 'string', 'max:80'],
            'name_bn' => ['nullable', 'string', 'max:80'],
            'icon' => ['nullable', 'string', 'max:40'],
        ]);

        $sub = Subcategory::create($data + [
            'family_id' => $family->id,
            'category_id' => $category->id,
            'is_system' => false,
            'is_active' => true,
            'is_archived' => false,
        ]);

        return response()->json(['subcategory' => $sub->toPublicArray()], 201);
    }

    public function updateSubcategory(Request $request, int $id)
    {
        $family = $this->family($request);
        $sub = Subcategory::where('family_id', $family->id)->where('id', $id)->first();
        abort_if($sub === null, 404);

        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:80'],
            'name_bn' => ['nullable', 'string', 'max:80'],
            'icon' => ['nullable', 'string', 'max:40'],
            'is_active' => ['sometimes', 'boolean'],
            'is_archived' => ['sometimes', 'boolean'],
        ]);

        $sub->update($data);
        return response()->json(['subcategory' => $sub->fresh()->toPublicArray()]);
    }

    public function destroySubcategory(Request $request, int $id)
    {
        $family = $this->family($request);
        $sub = Subcategory::where('family_id', $family->id)->where('id', $id)->first();
        abort_if($sub === null, 404);

        $isUsed = Transaction::where('family_id', $family->id)->where('subcategory_id', $id)->exists()
            || TransactionItem::where('family_id', $family->id)->where('subcategory_id', $id)->exists();

        if ($isUsed) {
            $sub->update(['is_archived' => true, 'is_active' => false]);
            return response()->json([
                'archived' => true,
                'message' => 'Subcategory has existing transactions, so it was archived.',
            ]);
        }

        $sub->delete();
        return response()->json(['archived' => false, 'message' => 'Subcategory deleted.']);
    }
}
