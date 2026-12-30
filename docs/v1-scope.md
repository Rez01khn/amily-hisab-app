# Family Hisab App — V1 Scope Freeze

Date: 2026-12-30
Decision: Ei porjonto ja final hoyeche, age setai banano hobe. Update/feature pore chinta kora hobe.

## V1 e Ja Thakbe (final)
1. Registration/login: alada ID, alada phone. Naam registration theke show korbe.
2. Family: production multi-family, invite code/link/QR diye join, existing member approve korbe.
3. ID privacy: karo login ID keu dekhbe na, user search nai. Family member ra sudhu naam + relation + earning status dekhbe.
4. Relation, admin nai: Father/Mother/Husband/Wife/Son/Daughter/Brother/Sister/Other. Sob member soman.
5. Income status: registration/join er somoy income kore ki na; na korle kar taka theke khoroch chole.
6. Income entry: earning member der salary/bonus/extra income, bank/bKash/Nagad/cash.
7. Khoroch entry: ke khoroch korlo + kar taka theke gelo alada, kothay/kake, ki jonno (category + note), shared/personal, sobai sob dekhte parbe.
8. Transfer/savings: double hisab hobe na. System nije perfect hisab rakhbe (integer paisa).
9. Dashboard: month er income, khoroch, baki, savings, ke koto khoroch, account balance.
10. History: filter/search/edit/delete.
11. Report: category chart, person report, month tulona, CSV/Excel export.
12. Budget + reminder V1 ei: category limit, 80%/100% warning, bhara/bill/EMI/DPS due reminder.
13. Month carry forward, PIN/fingerprint lock, Bangla + English.
14. Production ready: privacy policy, terms, account delete, admin panel (Filament), backup, crash reporting.

## Pore Chinta Hobe (V1 e na)
- Member remove korar rule (2 jon er confirm naki sudhu leave) — decision pending, V1 e sudhu leave thakbe
- Dhar/pawna hisab, savings goal, monthly PDF report
- Phone OTP login, premium payment (bKash/Play subscription)
- Bank/bKash auto-sync, multi-currency, investment tracking
- Login chara member profile (jader smartphone nai)

## Build Order
1. **Backend age:** Laravel project, database design, migration (users, families, family_members, invites, accounts, categories, transactions, budgets, reminders)
2. Auth + family create/invite/approve API + security policy + test
3. Transactions/accounts/categories API + hisab calculation test (paisa, transfer, funded_by)
4. Flutter app: auth, family join, dashboard
5. Income/khoroch entry, history, report/chart
6. Budget, reminder, PIN lock, Bangla/English
7. Test: nijer family + 5-10 family, Play Store internal testing, tarpor production

## First Sprint (shurur kaj)
- Laravel + PostgreSQL setup, .env, Sanctum
- Migration: users, families, family_members (relation, is_earning, funded_by), family_invites
- API: register, login, create family, invite create, join request, approve/reject, member list (ID chara)
- Test: onno family r data access kora jay na — ei test pass na hole samne jawa na
