# Family Hisab App — Production Tech Stack Recommendation

Date: 2026-12-30
Goal: Flutter app, production e onek family use korbe. Solo developer, job er pashe ~14 ghonta/week.
Feature list: feature-list.md

## Final Recommendation (ek line e)
**Flutter + Laravel API + PostgreSQL + Redis + Firebase (sudhu push/crash er jonno)**

Karon: Rezwan er stack-i Flutter + Laravel. Notun technology shikhte giye somoy nosto hobe na, data nijer server e thakbe, report/query full control e thakbe, pore premium subscription/bKash payment add kora shohoj hobe.

## Flutter App
- **State management: Riverpod** — Bloc er cheye kom boilerplate, solo dev er jonno fast. (GetX na: boro production app e maintain kora kothin hoy)
- **Navigation: go_router**
- **API call: Dio** (+ interceptor e token refresh, error handling)
- **Model: Freezed + json_serializable** — type-safe, vul kom
- **Local cache: Drift (SQLite)** — offline e history dekha, pore offline entry queue
- **Secure storage: flutter_secure_storage** — token rakhar jonno
- **PIN/fingerprint: local_auth**
- **Chart: fl_chart**
- **Language: Bangla + English** (flutter_localizations + intl), taka format ৳
- **Push: Firebase Cloud Messaging** + flutter_local_notifications (reminder)
- **Crash: Firebase Crashlytics** (analytics e taka r amount kokhono pathano jabe na)
- Architecture: feature-first folder (auth, family, dashboard, transactions, budget, reports), repository pattern

## Backend — Laravel
- **Latest stable Laravel, REST API** `/api/v1/...` (versioning thakle pore app update e purano version vangbe na)
- **Auth: Laravel Sanctum** (token) + Google login (Socialite). Phone OTP V2 te — SMS gateway te khoroch ache, age email+Google diye shuru
- **Database: PostgreSQL** — taka r hisab e transaction integrity sobcheye important
- **Redis** — cache, queue (notification, report export), rate limit
- **Scheduler** — proti din reminder check (bhara/bill/EMI due), budget warning
- **Admin panel: Filament** — user/family management, support
- **File storage: Cloudflare R2 / S3** — receipt photo (server er disk e na)
- **Email: Resend / SES / Mailgun** — password reset, verification
- Policy diye authorization: user sudhu nijer family r data-i access pabe

## Taka R Hisab — Sobcheye Important Rules
1. **Taka kokhono float/double e rakha jabe na.** Database e integer paisa (`amount_paisa`). ৳1,250.50 = 125050. Float e hisab mille na, production e ei vul-i sobcheye boro.
2. **Ekta-i transactions table** — type: income / expense / transfer / savings / adjustment. Balance alada kore save na kore transaction theke calculate (ba cached balance + transaction diye verify).
3. **Multi-family isolation:** prottek record e `family_id`. Prottek query te family check. Ek family r data onno family dekhle seta product shesh.
4. **Idempotency:** app theke prottek entry te client-generated UUID. Network problem e double submit holeo double entry hobe na.
5. **Audit log:** ke entry dilo, ke edit/delete korlo — record thakbe.
6. **Soft delete:** entry delete holeo database theke puropuri muche jabe na.

## Core Tables
users (name registration theke), families,
family_members (relation: father/mother/husband/wife/son/daughter/brother/sister/other + custom,
is_earning boolean, funded_by_member_id — non-earning hole kar taka theke khoroch chole; **admin role nai, sob member soman**),
accounts (bank/bKash/Nagad/cash — member ba family r), categories (system default + family custom),
transactions (spent_by_member_id + funded_by_member_id alada — ke khoroch korlo vs kar taka theke gelo),
budgets, recurring_reminders, attachments, audit_logs,
plans/subscriptions (premium er jonno ready, payment pore)

## Hosting / Production
- **VPS (Hetzner/DigitalOcean type)** + Docker ba Laravel Forge/Ploi diye deploy
- Nginx + HTTPS (Let's Encrypt), Cloudflare samne
- **Daily automatic database backup** alada jaygay + majhe majhe restore test (backup ache kintu restore hoy na — emon jeno na hoy)
- Staging + production alada environment
- GitHub Actions CI: test pass na hole deploy na
- Play Store: internal testing -> closed testing -> production. Privacy policy, terms, account deletion — Play Store er requirement, age thekei ready

## Ja Use Korbo Na (ar keno)
- **Firebase Firestore backend hisebe na** — family report, category total, month tulona type query Firestore e kothin + khoroch bare user barle. Firebase sudhu push + crash er jonno.
- **Supabase na (ekhon)** — valo, kintu Rezwan Laravel jane; nijer backend thakle premium/bKash/admin sob nijer control e. Supabase shikhle somoy jabe, lav kom.
- **Microservice na** — ekta Laravel monolith-i hajar hajar family r jonno jothesto. Boro hole pore vag kora jabe.
- **Phone OTP diye shuru na** — SMS khoroch + gateway jhamela. Email/Google age, user barle OTP.

## Build Order (job er pashe, rough estimate 6-8 week)
1. Week 1: Database design + Laravel API (auth, family, invite)
2. Week 2: Transactions/accounts/categories API + hisab er test
3. Week 3: Flutter auth + family join + dashboard
4. Week 4: Income/khoroch entry + history/filter
5. Week 5: Budget + reminder + report/chart
6. Week 6: PIN lock, Bangla/English, polish, bug fix
7. Week 7-8: Play Store internal test, nijer family + 5-10 ta family diye test, tarpor production

## Monetization Ready (V1 e payment na, kintu rasta ready)
- Free: 1 family, 2 member, basic hisab
- Premium: beshi member, budget/report advance, receipt photo, export
- Payment: Play Store subscription ba bKash (web theke) — user ashle decide

## Invite + ID Privacy + Security Design
- No user search/directory. Login ID (email/phone) family member der kacheo show na; sudhu naam + relation + earning status. Internal UUID screen e na.
- Invite: family_invites table (family_id, code_hash, created_by, expires_at, used_at, used_by). Code one-time, 24h expiry, revocable, rate-limited attempt. Link/QR e eki code.
- Join flow: registration -> invite code -> join request (pending member) -> existing member der jekono ekjon approve -> active member. Approve chara kono family data access nai.
- Authorization: prottek endpoint e Policy/middleware diye membership check; client er pathano family_id biswas na kore token er user theke verify. Onno family r resource e 404 (existence leak na).
- Auth security: Argon2/bcrypt password hash, Sanctum token expiry + device session list + logout all, login/invite rate limit, email verification.
- Transport/storage: HTTPS everywhere, DB/disk encryption at rest, encrypted daily backup, receipt file private bucket + signed URL.
- Audit log: invite create/approve/reject, member leave, entry edit/delete.
- Note: standard production model e server-side data encrypted at rest thakbe, kintu end-to-end encryption V1 e na (server e report/search lagbe bole). Privacy policy te clear likhte hobe data sell/share hobe na.
