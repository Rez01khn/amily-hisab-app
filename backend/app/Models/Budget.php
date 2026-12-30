<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class Budget extends Model
{
    protected $fillable = ['family_id','category_id','monthly_limit_paisa'];
    protected $casts = ['monthly_limit_paisa' => 'integer'];
    public function category() { return $this->belongsTo(Category::class); }
}
