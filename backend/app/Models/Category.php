<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;

class Category extends Model
{
    protected $fillable = ['family_id','name','name_bn','icon','is_system'];
    protected $casts = ['is_system' => 'boolean'];
    public function toPublicArray(): array
    {
        return ['id'=>$this->id,'name'=>$this->name,'name_bn'=>$this->name_bn,'icon'=>$this->icon,
                'is_system'=>(bool)$this->is_system,'is_custom'=>$this->family_id !== null];
    }
}
