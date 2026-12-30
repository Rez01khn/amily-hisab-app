# Family Hisab — V1 Codebase

Production family salary/expense app. **Flutter app + Laravel API + PostgreSQL.**
Sob family use korte parbe; proti family r hisab alada, karo ID keu dekhte parbe na.

```
code/
  backend/   Laravel 11 API (Sanctum token auth, PostgreSQL-ready)
  mobile/    Flutter app (Riverpod + go_router + Dio)
```

## VS Code e khola
1. Zip extract koro, VS Code e `code/` folder ta open koro.
2. Extension: PHP Intelephense / Laravel, Dart, Flutter.

## Backend chalano (age eta)
Dorkar: PHP 8.2+, Composer, PostgreSQL (ba quick test er jonno SQLite).

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate
```

`.env` e database set koro:
- **PostgreSQL:** age database banao `createdb family_hisab`, tarpor `.env` e
  `DB_CONNECTION=pgsql`, `DB_DATABASE=family_hisab`, `DB_USERNAME=...`, `DB_PASSWORD=...`
- **Quick SQLite test:** `.env` e `DB_CONNECTION=sqlite`, tarpor `touch database/database.sqlite`

```bash
php artisan migrate --seed     # table + default category
php artisan serve --host=0.0.0.0 --port=8000
php artisan test               # security + hisab test gula
```

Browser e `http://localhost:8000` khulle `{"app":"Family Hisab API"}` dekhabe.

> Note: ei zip e `vendor/` nai (size kom rakhar jonno). `composer install` dilei
> Laravel framework shoho sob package neme ashbe. Jodi kokhono fresh Laravel
> project er upor bosate chao, `app/ config/ database/ routes/ tests/` copy korlei hobe.

## Mobile chalano
Dorkar: Flutter SDK 3.3+.

```bash
cd mobile
flutter create . --project-name family_hisab   # android/ios platform folder banabe (lib/ thakbe)
flutter pub get
```

API URL set koro `lib/config/app_config.dart` e:
- Android emulator: `http://10.0.2.2:8000/api/v1` (default deya ache)
- Real phone (same Wi-Fi): `http://<PC-r LAN IP>:8000/api/v1`
  (backend `php artisan serve --host=0.0.0.0` diye chalate hobe)

```bash
flutter run
```

Android e HTTP (cleartext) allow korte `android/app/src/main/AndroidManifest.xml`
e `<application android:usesCleartextTraffic="true" ...>` add koro local test er jonno.
Production e HTTPS thakle eta lagbe na. Fingerprint lock er jonno
`MainActivity` ke `FlutterFragmentActivity` korte hobe (local_auth er niyom).

## Default test flow (5 minute)
1. App kholo → Register (naam, email, password) → **Notun family** banao
   (relation: Husband, Earning: on).
2. Dashboard e `+` → **Add income**: 60000, Salary, Cash account.
3. **Members** tab → Invite → code ta copy koro.
4. Onno phone/emulator (ba logout kore) → Register (wife er naam) →
   **Invite code ache** → code bosiye Check → relation Wife, Earning off,
   kar taka theke khoroch: husband select → Join request pathao.
5. Husband er phone e Members tab e request ashbe → ✓ approve.
6. Wife login kore `+` → **Add expense**: 1250.50, Bazar, kothay: Swapno,
   ki jonno: soptaher bazar. "Kar taka" Auto rekhe dao — husband er taka
   theke katbe, dashboard e duijon-i dekhte paba.
7. History te edit/delete, Budgets e Bazar limit 15000, Reminders e
   "Basa bhara" due day 5, Reports theke CSV download kore dekho.

## Function list (V1 e ja ja ache)

### Account & Family
- Register / login / logout / profile naam edit / account delete
- Family create (relation + income kore ki na)
- Invite code/link/QR: one-time, 24 ghonta expiry, cancel kora jay
- Join request + jekono member er approval (admin nai, sobai soman)
- Relation: Father/Mother/Husband/Wife/Son/Daughter/Brother/Sister/Other
- Income status: earning / non-earning + kar taka theke khoroch chole
- ID privacy: karo email/phone/ID keu dekhte parbe na, user search nai
- Leave family, earning status pore change

### Hisab (Ledger)
- Income entry: salary/bonus/extra, bank/bKash/Nagad/cash account
- Khoroch entry: ke khoroch korlo + kar taka theke gelo alada,
  kothay/kake, ki jonno, category, shared/personal
- Transfer (hat-khoroch, bank→cash): total taka bodlay na, double hisab nai
- Savings/DPS entry: khoroch na, alada bucket
- Adjustment entry: hisab milano (reconcile)
- Integer paisa hisab (float na), client UUID diye double entry atkay
- Account: bank/bKash/Nagad/cash/card, opening balance, live balance
- Category: default 13 ta + family custom add/edit/delete
- Entry edit/delete (soft delete) — sob total auto recalculate

### Dashboard / History / Report
- Month dashboard: opening (carry forward), income, khoroch, savings, baki taka
- Member card: ke income korlo, ke khoroch korlo, kar taka theke gelo
- Category chart (bar), account balance list, month change
- History: month/type/search filter, edit/delete
- Report: category %, member report, month tulona (API), CSV export

### Budget & Reminder
- Category monthly budget, 80% warning, 100% over alert, progress bar
- Reminder: bhara/bill/EMI/DPS due day, due list, paid mark
- Scheduler command `reminders:send-due` (daily 8am; FCM push pore wire korte hobe)

### App
- Bangla/English toggle, taka format ৳, PIN/fingerprint lock toggle
- Token secure storage e, API URL ek file e config

### Security
- Prottek API te server-side family membership check; onno family r data 404
- Password hash, login/invite rate limit, invite code hash + expiry + one-time
- Audit log: invite/approve/leave/entry edit-delete

## Pore update (V2 plan, ekhon nai)
Member remove rule, dhar/pawna, savings goal, phone OTP, Google login,
premium payment (bKash/Play), FCM push, receipt photo, offline entry queue,
Filament admin panel, Play Store release (privacy policy/terms shoho).

## Production deploy (short)
VPS e Nginx + PHP-FPM + PostgreSQL + Redis, HTTPS (Let's Encrypt),
`.env` e `APP_ENV=production`, `APP_DEBUG=false`, daily encrypted DB backup,
queue worker + scheduler cron (`* * * * * php artisan schedule:run`).
