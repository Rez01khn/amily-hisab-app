<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class TransactionItem extends Model
{
    protected $fillable = [
        'family_id',
        'transaction_id',
        'item_name',
        'category_id',
        'subcategory_id',
        'quantity',
        'unit',
        'unit_price_paisa',
        'total_price_paisa',
    ];

    protected $casts = [
        'quantity' => 'float',
        'unit_price_paisa' => 'integer',
        'total_price_paisa' => 'integer',
    ];

    public function transaction()
    {
        return $this->belongsTo(Transaction::class);
    }

    public function category()
    {
        return $this->belongsTo(Category::class);
    }

    public function subcategory()
    {
        return $this->belongsTo(Subcategory::class);
    }

    public function toPublicArray(): array
    {
        return [
            'id' => $this->id,
            'transaction_id' => $this->transaction_id,
            'item_name' => $this->item_name,
            'category_id' => $this->category_id,
            'category_name' => $this->category?->name,
            'category_name_bn' => $this->category?->name_bn,
            'category_icon' => $this->category?->icon,
            'category_color' => $this->category?->color,
            'subcategory_id' => $this->subcategory_id,
            'subcategory_name' => $this->subcategory?->name,
            'subcategory_name_bn' => $this->subcategory?->name_bn,
            'quantity' => (float) $this->quantity,
            'unit' => $this->unit,
            'unit_price_paisa' => (int) $this->unit_price_paisa,
            'total_price_paisa' => (int) $this->total_price_paisa,
        ];
    }
}
