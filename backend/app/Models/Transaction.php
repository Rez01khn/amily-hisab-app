<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class Transaction extends Model
{
    use SoftDeletes;

    public const TYPES = ['income', 'expense', 'transfer', 'savings', 'adjustment'];

    protected $fillable = [
        'family_id',
        'client_uuid',
        'type',
        'amount_paisa',
        'category_id',
        'subcategory_id',
        'account_id',
        'from_account_id',
        'to_account_id',
        'spent_by_member_id',
        'funded_by_member_id',
        'created_by_member_id',
        'payee',
        'source',
        'note',
        'meta',
        'scope',
        'is_shopping',
        'receipt_path',
        'transaction_date',
    ];

    protected $casts = [
        'amount_paisa' => 'integer',
        'meta' => 'array',
        'is_shopping' => 'boolean',
        'transaction_date' => 'date:Y-m-d',
    ];

    public function category() { return $this->belongsTo(Category::class); }
    public function subcategory() { return $this->belongsTo(Subcategory::class); }
    public function account() { return $this->belongsTo(Account::class); }
    public function fromAccount() { return $this->belongsTo(Account::class, 'from_account_id'); }
    public function toAccount() { return $this->belongsTo(Account::class, 'to_account_id'); }
    public function spentBy() { return $this->belongsTo(FamilyMember::class, 'spent_by_member_id'); }
    public function fundedBy() { return $this->belongsTo(FamilyMember::class, 'funded_by_member_id'); }
    public function createdBy() { return $this->belongsTo(FamilyMember::class, 'created_by_member_id'); }
    public function items() { return $this->hasMany(TransactionItem::class, 'transaction_id'); }

    public function toPublicArray(): array
    {
        $items = $this->relationLoaded('items')
            ? $this->items->map->toPublicArray()->values()->all()
            : [];

        return [
            'id' => $this->id,
            'client_uuid' => $this->client_uuid,
            'type' => $this->type,
            'amount_paisa' => (int) $this->amount_paisa,
            'category_id' => $this->category_id,
            'category_name' => $this->category?->name,
            'category_name_bn' => $this->category?->name_bn,
            'category_icon' => $this->category?->icon,
            'category_color' => $this->category?->color,
            'subcategory_id' => $this->subcategory_id,
            'subcategory_name' => $this->subcategory?->name,
            'subcategory_name_bn' => $this->subcategory?->name_bn,
            'account_id' => $this->account_id,
            'account_name' => $this->account?->name,
            'account_type' => $this->account?->type,
            'from_account_id' => $this->from_account_id,
            'from_account_name' => $this->fromAccount?->name,
            'to_account_id' => $this->to_account_id,
            'to_account_name' => $this->toAccount?->name,
            'spent_by_member_id' => $this->spent_by_member_id,
            'spent_by_name' => $this->spentBy?->display_name,
            'funded_by_member_id' => $this->funded_by_member_id,
            'funded_by_name' => $this->fundedBy?->display_name,
            'created_by_name' => $this->createdBy?->display_name,
            'payee' => $this->payee,
            'source' => $this->source,
            'note' => $this->note,
            'meta' => $this->meta,
            'scope' => $this->scope,
            'is_shopping' => (bool) $this->is_shopping,
            'receipt_path' => $this->receipt_path,
            'items' => $items,
            'transaction_date' => $this->transaction_date?->format('Y-m-d'),
        ];
    }
}
