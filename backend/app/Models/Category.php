<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Category extends Model
{
    protected $fillable = [
        'family_id',
        'name',
        'name_bn',
        'icon',
        'color',
        'is_system',
        'is_active',
        'is_archived',
        'sort_order',
    ];

    protected $casts = [
        'is_system' => 'boolean',
        'is_active' => 'boolean',
        'is_archived' => 'boolean',
        'sort_order' => 'integer',
    ];

    public function subcategories()
    {
        return $this->hasMany(Subcategory::class);
    }

    public function transactions()
    {
        return $this->hasMany(Transaction::class);
    }

    public function items()
    {
        return $this->hasMany(TransactionItem::class);
    }

    public function toPublicArray(?int $familyId = null): array
    {
        $subs = $this->relationLoaded('subcategories')
            ? $this->subcategories
                ->filter(fn ($s) => $familyId === null || $s->family_id === null || $s->family_id === $familyId)
                ->values()
                ->map->toPublicArray()
            : [];

        return [
            'id' => $this->id,
            'name' => $this->name,
            'name_bn' => $this->name_bn,
            'icon' => $this->icon,
            'color' => $this->color ?? '#0E7C66',
            'is_system' => (bool) $this->is_system,
            'is_custom' => $this->family_id !== null,
            'is_active' => (bool) $this->is_active,
            'is_archived' => (bool) $this->is_archived,
            'sort_order' => (int) $this->sort_order,
            'subcategories' => $subs,
        ];
    }
}
