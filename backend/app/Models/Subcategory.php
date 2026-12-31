<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Subcategory extends Model
{
    protected $fillable = [
        'family_id',
        'category_id',
        'name',
        'name_bn',
        'icon',
        'is_system',
        'is_active',
        'is_archived',
    ];

    protected $casts = [
        'is_system' => 'boolean',
        'is_active' => 'boolean',
        'is_archived' => 'boolean',
    ];

    public function category()
    {
        return $this->belongsTo(Category::class);
    }

    public function transactions()
    {
        return $this->hasMany(Transaction::class);
    }

    public function items()
    {
        return $this->hasMany(TransactionItem::class);
    }

    public function toPublicArray(): array
    {
        return [
            'id' => $this->id,
            'category_id' => $this->category_id,
            'name' => $this->name,
            'name_bn' => $this->name_bn,
            'icon' => $this->icon,
            'is_system' => (bool) $this->is_system,
            'is_custom' => $this->family_id !== null,
            'is_active' => (bool) $this->is_active,
            'is_archived' => (bool) $this->is_archived,
        ];
    }
}
