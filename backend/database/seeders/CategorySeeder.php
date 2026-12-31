<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Subcategory;
use Illuminate\Database\Seeder;

class CategorySeeder extends Seeder
{
    public function run(): void
    {
        $categories = [
            [
                'name' => 'Food & Grocery',
                'name_bn' => 'খাবার ও বাজার',
                'icon' => 'shopping-basket',
                'color' => '#0D9B75',
                'subs' => [
                    ['Fish & Meat', 'মাছ-মাংস'],
                    ['Vegetables', 'শাকসবজি'],
                    ['Rice, Lentils & Oil', 'চাল, ডাল ও তেল'],
                    ['Fruits', 'ফলমূল'],
                    ['Milk & Eggs', 'দুধ ও ডিম'],
                    ['Spices', 'মসলা'],
                    ['Restaurant & Fast Food', 'রেস্টুরেন্ট ও ফাস্টফুড'],
                ],
            ],
            [
                'name' => 'Household & Cleaning',
                'name_bn' => 'ঘর ও পরিষ্কার-পরিচ্ছন্নতা',
                'icon' => 'cleaning',
                'color' => '#14B8A6',
                'subs' => [
                    ['Soap & Detergent', 'সাবান ও ডিটারজেন্ট'],
                    ['Laundry Supplies', 'কাপড় ধোয়ার সামগ্রী'],
                    ['Floor & Room Cleaner', 'ঘর পরিষ্কারের সামগ্রী'],
                    ['Broom & Mop', 'ঝাড়ু ও মোছার সরঞ্জাম'],
                    ['Tissue & Toiletries', 'টিস্যু ও টয়লেট সামগ্রী'],
                    ['Dishwashing Supplies', 'বাসন পরিষ্কারের সামগ্রী'],
                    ['Other Household Items', 'অন্যান্য গৃহস্থালি পণ্য'],
                ],
            ],
            [
                'name' => 'Housing',
                'name_bn' => 'বাসা ও রক্ষণাবেক্ষণ',
                'icon' => 'home',
                'color' => '#3B82F6',
                'subs' => [
                    ['House Rent', 'বাসা ভাড়া'],
                    ['Repair & Maintenance', 'মেরামত'],
                    ['Furniture', 'আসবাবপত্র'],
                    ['Other Home Items', 'ঘরের অন্যান্য জিনিস'],
                ],
            ],
            [
                'name' => 'Clothing & Personal Care',
                'name_bn' => 'পোশাক ও ব্যক্তিগত ব্যবহার',
                'icon' => 'bag',
                'color' => '#8B5CF6',
                'subs' => [
                    ['Clothes', 'জামা-কাপড়'],
                    ['Shoes', 'জুতা'],
                    ['Cosmetics', 'প্রসাধনী'],
                    ['Shampoo & Skin Care', 'শ্যাম্পু ও স্কিন কেয়ার'],
                    ['Haircut & Grooming', 'চুল কাটানো'],
                ],
            ],
            [
                'name' => 'Healthcare',
                'name_bn' => 'চিকিৎসা',
                'icon' => 'heart',
                'color' => '#EF4444',
                'subs' => [
                    ['Medicine', 'ওষুধ'],
                    ['Doctor Fee', 'ডাক্তার ফি'],
                    ['Hospital', 'হাসপাতাল'],
                    ['Medical Tests', 'পরীক্ষা-নিরীক্ষা'],
                ],
            ],
            [
                'name' => 'Transportation',
                'name_bn' => 'যাতায়াত',
                'icon' => 'bus',
                'color' => '#F59E0B',
                'subs' => [
                    ['Bus', 'বাস'],
                    ['Rickshaw', 'রিকশা'],
                    ['CNG', 'CNG'],
                    ['Uber / Pathao', 'Uber / Pathao'],
                    ['Fuel', 'জ্বালানি'],
                    ['Vehicle Repair', 'গাড়ি মেরামত'],
                ],
            ],
            [
                'name' => 'Utilities',
                'name_bn' => 'ইউটিলিটি বিল',
                'icon' => 'receipt',
                'color' => '#EAB308',
                'subs' => [
                    ['Electricity Bill', 'বিদ্যুৎ বিল'],
                    ['Gas Bill', 'গ্যাস বিল'],
                    ['Water Bill', 'পানির বিল'],
                    ['Internet', 'ইন্টারনেট'],
                    ['Mobile Recharge', 'মোবাইল রিচার্জ'],
                    ['TV Bill', 'TV বিল'],
                ],
            ],
            [
                'name' => 'Education',
                'name_bn' => 'শিক্ষা',
                'icon' => 'school',
                'color' => '#06B6D4',
                'subs' => [
                    ['School / College Fee', 'স্কুল / কলেজ ফি'],
                    ['Books', 'বই'],
                    ['Stationery', 'খাতা ও কলম'],
                    ['Coaching', 'কোচিং'],
                    ['Course & Training', 'কোর্স ও ট্রেনিং'],
                ],
            ],
            [
                'name' => 'Family & Social',
                'name_bn' => 'সামাজিক ও পারিবারিক',
                'icon' => 'gift',
                'color' => '#EC4899',
                'subs' => [
                    ['Guest Hospitality', 'অতিথি আপ্যায়ন'],
                    ['Gift', 'উপহার'],
                    ['Events', 'অনুষ্ঠান'],
                    ['Invitation / Dawat', 'দাওয়াত'],
                    ['Help Relatives', 'আত্মীয়স্বজনকে সাহায্য'],
                ],
            ],
            [
                'name' => 'Savings',
                'name_bn' => 'সঞ্চয়',
                'icon' => 'piggy-bank',
                'color' => '#10B981',
                'subs' => [
                    ['Monthly Savings', 'মাসিক সঞ্চয়'],
                    ['Emergency Fund', 'জরুরি ফান্ড'],
                    ['Future Plan', 'ভবিষ্যৎ পরিকল্পনা'],
                ],
            ],
            [
                'name' => 'Loan & Installment',
                'name_bn' => 'ঋণ ও কিস্তি',
                'icon' => 'credit-card',
                'color' => '#F97316',
                'subs' => [
                    ['Loan Installment', 'ঋণের কিস্তি'],
                    ['Credit Card Bill', 'ক্রেডিট কার্ড বিল'],
                    ['Personal Loan Repay', 'ব্যক্তিগত ঋণ পরিশোধ'],
                ],
            ],
            [
                'name' => 'Others',
                'name_bn' => 'অন্যান্য',
                'icon' => 'dots',
                'color' => '#64748B',
                'subs' => [],
            ],
        ];

        $keepNames = collect($categories)->pluck('name')->all();

        // Archive old legacy system categories (keeps existing transactions intact)
        Category::whereNull('family_id')
            ->where('is_system', true)
            ->whereNotIn('name', $keepNames)
            ->update(['is_active' => false, 'is_archived' => true]);

        foreach ($categories as $idx => $cat) {
            $category = Category::updateOrCreate(
                ['family_id' => null, 'name' => $cat['name']],
                [
                    'name_bn' => $cat['name_bn'],
                    'icon' => $cat['icon'],
                    'color' => $cat['color'],
                    'is_system' => true,
                    'is_active' => true,
                    'is_archived' => false,
                    'sort_order' => $idx + 1,
                ]
            );

            foreach ($cat['subs'] as [$subEn, $subBn]) {
                Subcategory::updateOrCreate(
                    [
                        'family_id' => null,
                        'category_id' => $category->id,
                        'name' => $subEn,
                    ],
                    [
                        'name_bn' => $subBn,
                        'icon' => $cat['icon'],
                        'is_system' => true,
                        'is_active' => true,
                        'is_archived' => false,
                    ]
                );
            }
        }
    }
}
