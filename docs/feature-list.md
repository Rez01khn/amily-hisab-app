# Family Salary & Expense App — Feature List (Final V1, 2026-12-30)

Date: 2026-12-30
Users: Production app — onek family use korbe. Proti family te registration kora member ra (husband-wife shoho family r onno member o hote pare, naam hardcode na)
Purpose: Family r sobar salary/income ek jaygay rakha, ar kothay koto taka gelo, ki jonno gelo — tar pura hisab rakha. Eita sob family r common somossa, tai product hisebe banano hobe.

## V1 — Must Have

### 0. Account & Family (decided 2026-12-30: alada phone, alada ID)
- Duijon er alada ID (email/phone + password, ba Google login)
- Registration er somoy je naam dibe, app er sob jaygay sei naam-i show korbe (dashboard, income, khoroch, report — kothao "Wife"/fixed naam thakbe na)
- Profile theke naam pore edit kora jabe, edit korle sob jaygay auto update hobe
- Proti user ekta "Family" workspace banate parbe ba invite code/link diye onner family te join korte parbe (multi-family production system: ek family r data onno family kokhono dekhte parbe na)
- Family te ekadhik member thakte parbe. **Kono Admin thakbe na** (decided 2026-12-30) — sob member soman. Member der porichoy hobe real family relation diye: Father / Mother / Husband / Wife / Son / Daughter / Brother / Sister / Other (custom lekha jabe)
- Sobai alada phone theke entry dibe, sob entry sync hobe sobar phone ei
- Ke entry dilo system auto record rakhbe (login theke)
- Onner hoye entry deya jabe, kintu "ke dilo" ar "ke entry korlo" alada thakbe
- Password reset, logout
- PIN/fingerprint lock (phone hate pelei jeno hisab na dekha jay)
- Visibility (decided 2026-12-30): sob khoroch — shared hok ba personal — duijon-i detail shoho dekhte parbe. Kichu private thakbe na.

### 0.1 Member Relation + Income Status (decided 2026-12-30)
- Registration / family te join korar somoy prottek member er kach theke jene nite hobe:
  1. Naam (jeta show korbe)
  2. Family relation: Father / Mother / Husband / Wife / Son / Daughter / Brother / Sister / Other
  3. **Income kore ki kore na** (Earning / Non-earning)
- Non-earning hole aro jene nite hobe: **kar taka theke tar khoroch chole** (family r ekjon earning member select korte hobe, jemon wife job na korle husband)
- Khoroch entry te duita jinish alada thakbe:
  - **Ke khoroch korlo** (jemon wife bazar korlo)
  - **Kar taka theke gelo** (jemon husband er taka) — non-earning member er khetre system default vabe tar select kora earning member ke bosabe, chaile entry r somoy bodlano jabe
- Earning member non-earning member ke hat-khoroch dile seta Transfer: earning member er account theke kete non-earning member er cash/bKash e dhukbe. Pore se khoroch korle tar account theke katbe — double hisab hobe na.
- Income entry sudhu earning member der jonno default; non-earning member er majhe majhe taka ashle (gift, etc.) setao income hisebe deya jabe.
- Status pore bodlano jabe: wife job pele Non-earning -> Earning kore dile ager hisab bodlabe na, notun hisab notun status e cholbe.
- Report e dekha jabe: ke income korlo, kar khoroch kar taka theke gelo (jemon: Wife er khoroch 18,000 — Husband er taka theke).
- Chhele-meye (Son/Daughter) student hole tarao non-earning, tader khoroch Father/Mother er taka theke dekhabe.
- Admin na thakay sob member invite code share korte parbe, nijer profile/status nije edit korte parbe, family chhere jete parbe (leave). Keu kauke jor kore remove korte parbe na.

### 1. Dashboard (Home)
- Ei month er total income (duijon er registered naam diye alada koreo dekha jabe)
- Ei month er total khoroch
- Baki taka (income - khoroch - savings)
- Savings e koto gelo
- Ke koto khoroch korlo (duijon er registered naam diye alada)
- Sobcheye beshi khoroch kon category te
- Month change kore ager month dekha

### 2. Income Entry
- Ke pelo: family member der registered naam theke select
- Amount (taka)
- Date
- Source: Salary / Bonus / Extra income / Other
- Kothay dhuklo: Bank / bKash / Nagad / Cash
- Note (optional)

### 3. Expense Entry
- Ke dilo: family member der registered naam theke select
- Amount (taka)
- Date
- Kothay / kake dilo (free text, jemon: "Basa malik", "Swapno", "Ma")
- Ki jonno: category + note
- Payment method: Cash / bKash / Nagad / Bank / Card
- Type: Shared (family) / Personal
- Photo/receipt attach (optional, v1.5 teo jete pare)

### 4. Categories (default, pore add/edit kora jabe)
Basa bhara, Bazar, Bill (gas/pani/biddut/internet), Transport,
Bahire khawa, Shopping, Family te pathano, Medicine/Doctor,
EMI/Loan, Savings/DPS, Personal, Gift, Other

### 5. History
- Sob income + khoroch ek list e, date onujayi
- Filter: month / person / category / shared-personal
- Search: note ba kake dilo diye
- Entry edit / delete

### 6. Report
- Category onujayi khoroch (chart + taka + %)
- Person onujayi khoroch
- Month vs ager month tulona
- Month er hisab export (CSV/Excel)

### 7. Month System
- Proti month alada hisab
- Ager month er baki taka porer month e carry forward (opening balance)
- Salary dhuklei notun month er hisab shuru korar option

### 8. Budget + Reminder (decided 2026-12-30: V1 ei thakbe)
- Category onujayi monthly budget limit set kora (jemon bazar 15,000)
- Budget er 80% par hole warning, 100% par hole alert — duijon er phone ei
- Dashboard e prottek category te budget er koto % khoroch holo progress bar
- Fixed khoroch reminder: bhara, bill, EMI, DPS — due date er age notification
- Reminder theke ek tap e payment entry deya jabe, dile reminder auto off

## V2 — Pore Add Kora Jabe
- Dhar / pawna hisab: kauke dhar dile ba nile tar record
- Savings goal: jemon "Emergency fund 1 lakh", progress bar
- Monthly PDF report

## V1 e Na (complexity barabe, ekhon lagbe na)
- Bank/bKash auto-sync
- Multi-currency
- Investment / share tracking

## Taka Hisab Model — Decided 2026-12-30
System nijei perfectly hisab rakhbe; user sudhu entry dibe, kono manual total korte hobe na.
Duitai view ekshathe thakbe ek-i data theke:
- **Family (joint) hisab:** duijon er total income, total khoroch, baki taka
- **Person hisab:** prottek member er income/khoroch/baki tar registered naam diye alada

### Ledger Rules
- Prottek entry ekta transaction: Income / Expense / Transfer / Savings
- Baki taka = Opening balance + Total income - Total khoroch - Savings e rakha taka
- Transfer (ek member -> onno member, bank -> cash, bank -> bKash) income-o na, khoroch-o na; total taka same thake, sudhu jayga bodlay. Tai double hisab hobe na.
- Savings/DPS e taka rakha khoroch na; alada savings bucket e jabe.
- Entry edit/delete hole sob total, balance, report auto recalculate hobe.
- Account onujayi balance: Bank / bKash / Nagad / Cash — konta te koto ache system dekhabe.
- Month sheshe baki taka porer month er opening balance hobe.
- Hisab milano (reconcile): system er balance er shathe ashol bank/cash balance na mille, karon shoho adjustment entry deya jabe, jate hisab kokhono hariye na jay.

## Production Requirements (2026-12-30 e add)
- Play Store e publish korar moto: privacy policy, terms, account delete option, support email
- Admin panel: user/family dekha, problem hole support deya
- Daily automatic backup + restore test
- Crash reporting, app version update force korar bebostha
- Free/Premium plan er bebostha schema te ready thakbe (payment V1 e na thakleo)
- Bangla + English language

## Open Decisions
- Nai. Feature list final. Build route: Flutter (decided). Tech stack: tech-stack.md

## Family te Add + ID Privacy + Security (decided 2026-12-30)
- **Karo ID keu janbe na:** app e phone/email/name diye user search kora jabe na, kono public directory nai. Family member rao ekjon arekjon er login ID (email/phone) dekhte parbe na — sudhu naam, relation, earning status dekhbe. Internal user ID kokhono screen e show korbe na.
- **Family te add hobe invite diye, ID diye na:**
  1. Family r jekono member app theke Invite banabe — ekta code + link + QR code ashbe
  2. Code/link ta se nije WhatsApp e pathabe ba shamne thakle QR scan korabe (app karo kache nije theke kichu pathabe na)
  3. Notun member registration kore (naam, relation, income kore ki na) code/link/QR diye join request pathabe
  4. Family r existing member der phone e request jabe ("X, Son hisebe join korte chai") — jekono ekjon approve korlei se family te dhukbe (admin nai bole sobai approve korte parbe)
  5. Approve na hole se family r kichui dekhte parbe na
- **Invite code er security:** code random, ekbar use korlei sesh (one-time), 24 ghonta por expire, chaile jekono somoy cancel/regenerate. Database e code hash kore rakha, bar bar vul code try korle lock (rate limit).
- **Data security:** prottek API request e server check korbe user oi family r member ki na. Bahirer keu family/transaction er ID guess kore try korleo data pabe na (404). Password hash, login e rate limit, token expiry, HTTPS, phone e PIN/fingerprint lock, encrypted backup.
- **Leave family:** member family chhere gele tar access sathe sathe bondho. Tar ager entry gula family hisab e naam shoho theke jabe, na hole purano hisab venge jabe.
