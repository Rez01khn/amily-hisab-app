/// Simple Bangla/English toggle for main labels.
/// Bangla mode e pura Bangla, English mode e pura English — Banglish mix na.
class S {
  final bool bn;
  const S(this.bn);
  String get appName => bn ? 'পরিবার হিসাব' : 'Family Hisab';
  String get tagline => bn ? 'সহজ হিসাব, প্রতিদিন' : 'Simple hisab, every day';
  String get login => bn ? 'লগইন' : 'Login';
  String get register => bn ? 'রেজিস্ট্রেশন' : 'Register';
  String get name => bn ? 'নাম' : 'Name';
  String get email => 'Email';
  String get password => bn ? 'পাসওয়ার্ড' : 'Password';
  String get dashboard => bn ? 'ড্যাশবোর্ড' : 'Dashboard';
  String get history => bn ? 'হিসাব' : 'History';
  String get members => bn ? 'সদস্য' : 'Members';
  String get more => bn ? 'আরও' : 'More';
  String get income => bn ? 'আয়' : 'Income';
  String get expense => bn ? 'খরচ' : 'Expense';
  String get savings => bn ? 'সঞ্চয়' : 'Savings';
  String get remaining => bn ? 'বাকি টাকা' : 'Remaining';
  String get balance => bn ? 'বাকি' : 'Balance';
  String get opening => bn ? 'আগের মাসের বাকি' : 'Opening balance';
  String get addIncome => bn ? 'আয় যোগ করো' : 'Add income';
  String get addExpense => bn ? 'খরচ যোগ করো' : 'Add expense';
  String get transfer => bn ? 'ট্রান্সফার' : 'Transfer';
  String get addSavings => bn ? 'সঞ্চয়ে রাখো' : 'Add savings';
  String get amount => bn ? 'টাকার পরিমাণ' : 'Amount (taka)';
  String get howMuchIncome => bn ? 'কত টাকা আয় হলো?' : 'How much income?';
  String get howMuchExpense => bn ? 'কত টাকা খরচ হলো?' : 'How much was spent?';
  String get howMuchTransfer => bn ? 'কত টাকা পাঠাবে?' : 'How much to transfer?';
  String get howMuchSavings => bn ? 'কত টাকা সঞ্চয়ে রাখবে?' : 'How much to save?';
  String get whoSpent => bn ? 'কে খরচ করলো' : 'Who spent';
  String get whoReceived => bn ? 'কে পেলো' : 'Who received';
  String get whoseMoney => bn ? 'কার টাকা' : 'Whose money';
  String get where => bn ? 'কোথায় / কাকে দিলো' : 'Where / to whom';
  String get why => bn ? 'কি জন্য' : 'What for (note)';
  String get noteOptional => bn ? 'নোট যোগ করো (ঐচ্ছিক)' : 'Add a note (optional)';
  String get category => bn ? 'ক্যাটাগরি' : 'Category';
  String get account => bn ? 'অ্যাকাউন্ট' : 'Account';
  String get save => bn ? 'সেভ করো' : 'Save';
  String get saveIncome => bn ? 'আয় সেভ করো' : 'Save income';
  String get saveExpense => bn ? 'খরচ সেভ করো' : 'Save expense';
  String get budgets => bn ? 'বাজেট' : 'Budgets';
  String get reminders => bn ? 'রিমাইন্ডার' : 'Reminders';
  String get reports => bn ? 'রিপোর্ট' : 'Reports';
  String get settings => bn ? 'সেটিংস' : 'Settings';
  String get invite => bn ? 'ইনভাইট কোড দিয়ে সদস্য যোগ করো' : 'Add member with invite code';
  String get addMember => bn ? 'সদস্য যোগ করো' : 'Add member';
  String get earning => bn ? 'আয় করে' : 'Earning';
  String get nonEarning => bn ? 'আয় করে না' : 'Non-earning';
  String get relation => bn ? 'সম্পর্ক' : 'Relation';
  String get shared => bn ? 'পরিবারের' : 'Shared';
  String get personal => bn ? 'ব্যক্তিগত' : 'Personal';
  String get search => bn ? 'খুঁজুন (কাকে/কি জন্য)' : 'Search payee/note';
  String get logout => bn ? 'লগআউট' : 'Logout';
  String get leaveFamily => bn ? 'পরিবার ছেড়ে যান' : 'Leave family';
  String get seeAll => bn ? 'সব দেখুন' : 'See all';
  String get recentExpense => bn ? 'সাম্প্রতিক খরচ' : 'Recent expenses';
  String get noExpenseThisMonth => bn ? 'এই মাসে খরচ নেই' : 'No expenses this month';
  String get noEntryThisMonth => bn ? 'এই মাসে কোনো হিসাব নেই' : 'No entries this month';
  String get firstExpenseCta =>
      bn ? 'প্রথম খরচ যোগ করো' : 'Add your first expense';
  String get dataError =>
      bn ? 'তথ্য আসছে না। সার্ভার চালু আছে কিনা দেখো।' : 'Could not load data. Check the server.';
  String get salary => bn ? 'বেতন' : 'Salary';
  String get bonus => bn ? 'বোনাস' : 'Bonus';
  String get extraIncome => bn ? 'বাড়তি আয়' : 'Extra income';
  String get other => bn ? 'অন্যান্য' : 'Other';
  String get auto => bn ? 'অটো' : 'Auto';
  String get today => bn ? 'আজ' : 'Today';
  String get date => bn ? 'তারিখ' : 'Date';
  String get fromAccount => bn ? 'কোন অ্যাকাউন্ট থেকে' : 'From account';
  String get toAccount => bn ? 'কোন অ্যাকাউন্টে' : 'To account';
  String get all => bn ? 'সব' : 'All';
  String get edit => bn ? 'সম্পাদনা' : 'Edit';
  String get delete => bn ? 'মুছে ফেলো' : 'Delete';
  String get cancel => bn ? 'না' : 'Cancel';
  String get ok => bn ? 'ঠিক আছে' : 'OK';
  String get copy => bn ? 'কপি করো' : 'Copy';
  String get joinRequests => bn ? 'যোগ দেওয়ার অনুরোধ' : 'Join requests';
  String get inviteCode => bn ? 'ইনভাইট কোড' : 'Invite code';
  String get inviteHelp => bn
      ? 'কোডটা WhatsApp-এ পাঠাও বা QR স্ক্যান করাও। একবারই ব্যবহার হবে, ২৪ ঘণ্টা পর মেয়াদ শেষ।'
      : 'Send the code on WhatsApp or let them scan the QR. One-time use, expires in 24 hours.';
  String get idPrivacy => bn
      ? 'কারো আইডি/ইমেইল কেউ দেখতে পারবে না। পরিবারে যোগ হবে শুধু ইনভাইট কোড দিয়ে।'
      : 'Nobody can see anyone\'s ID/email. Members join only with an invite code.';
  String lastSalaryAgain(String amount) =>
      bn ? 'গত মাসের বেতন $amount আবার যোগ করো' : 'Add last salary $amount again';
  String spentFrom(String amount, String funder) =>
      bn ? 'খরচ $amount — $funder-এর টাকা থেকে' : 'Spent $amount — from $funder\'s money';
}
