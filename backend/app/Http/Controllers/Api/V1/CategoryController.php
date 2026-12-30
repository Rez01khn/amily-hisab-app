<?php
namespace App\Http\Controllers\Api\V1;
use App\Http\Controllers\Api\V1\Concerns\ResolvesFamily;
use App\Http\Controllers\Controller;
use App\Models\Category;
use Illuminate\Http\Request;

class CategoryController extends Controller
{
    use ResolvesFamily;

    public function index(Request $request)
    {
        $family = $this->family($request);
        $categories = Category::whereNull('family_id')->orWhere('family_id', $family->id)
            ->orderByDesc('is_system')->orderBy('id')->get()->map->toPublicArray();
        return response()->json(['categories' => $categories]);
    }

    public function store(Request $request)
    {
        $family = $this->family($request);
        $data = $request->validate([
            'name' => ['required','string','max:80'],
            'name_bn' => ['nullable','string','max:80'],
            'icon' => ['nullable','string','max:40'],
        ]);
        $category = Category::create($data + ['family_id' => $family->id, 'is_system' => false]);
        return response()->json(['category' => $category->toPublicArray()], 201);
    }

    public function update(Request $request, int $id)
    {
        $family = $this->family($request);
        // System categories are shared by all families and cannot be edited.
        $category = $family->categories()->where('id', $id)->first();
        abort_if($category === null, 404);
        $data = $request->validate([
            'name' => ['sometimes','string','max:80'],
            'name_bn' => ['nullable','string','max:80'],
            'icon' => ['nullable','string','max:40'],
        ]);
        $category->update($data);
        return response()->json(['category' => $category->fresh()->toPublicArray()]);
    }

    public function destroy(Request $request, int $id)
    {
        $family = $this->family($request);
        $category = $family->categories()->where('id', $id)->first();
        abort_if($category === null, 404);
        $category->delete();
        return response()->json(['message' => 'Category deleted.']);
    }
}
