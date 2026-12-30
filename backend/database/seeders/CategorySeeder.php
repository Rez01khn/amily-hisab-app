<?php
namespace Database\Seeders;
use App\Models\Category;
use Illuminate\Database\Seeder;

class CategorySeeder extends Seeder
{
    public function run(): void
    {
        $defaults = [
            ['Basa Bhara', 'বাসা ভাড়া', 'home'],
            ['Bazar', 'বাজার', 'shopping-basket'],
            ['Bill', 'বিল', 'receipt'],
            ['Transport', 'যাতায়াত', 'bus'],
            ['Bahire Khawa', 'বাইরে খাওয়া', 'utensils'],
            ['Shopping', 'কেনাকাটা', 'bag'],
            ['Family te Pathano', 'পরিবারে পাঠানো', 'send'],
            ['Medicine/Doctor', 'ওষুধ/ডাক্তার', 'heart'],
            ['EMI/Loan', 'কিস্তি/ঋণ', 'credit-card'],
            ['Savings/DPS', 'সঞ্চয়/DPS', 'piggy-bank'],
            ['Personal', 'ব্যক্তিগত', 'user'],
            ['Gift', 'উপহার', 'gift'],
            ['Other', 'অন্যান্য', 'dots'],
        ];
        foreach ($defaults as [$name, $bn, $icon]) {
            Category::updateOrCreate(
                ['family_id' => null, 'name' => $name],
                ['name_bn' => $bn, 'icon' => $icon, 'is_system' => true]
            );
        }
    }
}
