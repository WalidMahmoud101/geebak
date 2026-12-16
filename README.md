<div align="center">

# جيبك · Geebak 💚

[العربية](#arabic) · [English](#english)

**كل اللي في جيبك، لحظة بلحظة · Everything in your pocket, moment by moment**

جيبك لإدارة فلوسك بالعربي والإنجليزي. على أندرويد تقدر تسجل من الرسائل والإشعارات، وعلى الآيفون تقدر تستورد النص من الاختصارات.

Track accounts, spending, reimbursements and household supplies in Arabic or English. Android can capture messages and notifications. The iOS build accepts text through Shortcuts.

[![النسخة](https://img.shields.io/github/v/release/WalidMahmoud101/geebak?label=%D8%A2%D8%AE%D8%B1%20%D9%86%D8%B3%D8%AE%D8%A9&color=0F9D75)](https://github.com/WalidMahmoud101/geebak/releases/latest)
![Android](https://img.shields.io/badge/Android-8%2B-3DDC84?logo=android&logoColor=white)
[![الترخيص](https://img.shields.io/badge/%D8%A7%D9%84%D8%AA%D8%B1%D8%AE%D9%8A%D8%B5-MIT-blue)](LICENSE)
![Kotlin](https://img.shields.io/badge/Kotlin-2.0-7F52FF?logo=kotlin&logoColor=white)
![Compose](https://img.shields.io/badge/Jetpack%20Compose-Material3-4285F4?logo=jetpackcompose&logoColor=white)

[**⬇️ نزّل نسخة أندرويد / Download for Android**](https://github.com/WalidMahmoud101/geebak/releases/latest) · [**🌐 صفحة التطبيق / Website**](https://walidmahmoud101.github.io/geebak/about.html)

</div>

<div align="center">
<img src="docs/screenshots/1_home_light.png" width="230" alt="الرئيسية / Home">
<img src="docs/screenshots/1_home_dark.png" width="230" alt="الرئيسية داكن / Dark home">
<img src="docs/screenshots/2_txns_light.png" width="230" alt="العمليات / Transactions">
</div>
<div align="center">
<img src="docs/screenshots/3_reports_light.png" width="230" alt="التقارير / Reports">
<img src="docs/screenshots/4_accounts_light.png" width="230" alt="الحسابات / Accounts">
<img src="docs/screenshots/5_company_dark.png" width="230" alt="مصاريف الشركة / Company expenses">
<img src="docs/screenshots/about_light.png" width="230" alt="عن جيبك / About Geebak">
</div>
<div align="center">
<img src="docs/screenshots/web/6_stock_light.webp" width="230" alt="المخزون / Inventory">
<img src="docs/screenshots/web/7_shopping_light.webp" width="230" alt="قائمة الشراء / Shopping list">
<img src="docs/screenshots/web/8_receipt_light.webp" width="230" alt="مراجعة الفاتورة / Receipt review">
<img src="docs/screenshots/invoice.png" width="230" alt="فاتورة مصاريف الشركة / Company invoice">
</div>

> الصور من بيانات تجريبية، مش بيانات حقيقية. / Screenshots use sample data, not real financial records.

---

<a id="arabic"></a>

## العربية

### جيبك على الآيفون

<div align="center">
<img src="docs/screenshots/ios/arhome.png" width="230" alt="الرئيسية في جيبك على الآيفون">
<img src="docs/screenshots/ios/arreports.png" width="230" alt="الداخل والخارج على الآيفون">
<img src="docs/screenshots/ios/arsettings.png" width="230" alt="اختيار لغة جيبك على الآيفون">
</div>

في البناء ٨، اضغط على 🌐 في الرئيسية علشان تبدّل بين العربي والإنجليزي. من **الإعدادات ← لغة التطبيق** تقدر تختار **حسب لغة الآيفون**. في المخزون جرّب تكتب «طماطم» أو «tomatoes» علشان توصل لنفس الصنف.

افتح الحساب لمراجعة حركته، أو افتح أي عملية من التقارير لتعديلها. في فواتير الشركة اختار بين البنود المحددة والمستحقة وكل المصاريف بالعملة المختارة.

من **الإعدادات ← الوكلاء والاختصارات** اختار الحساب المناسب لكل مصدر أو سيب التنبيهات للمراجعة. في تطبيق الاختصارات، مرّر نص رسالة البنك أو إشعار التطبيق لإجراء **استيراد رسالة بنك إلى جيبك** أو **استيراد إشعار InstaPay إلى جيبك**. لو الأتمتة مش بتمرّر النص، افتح الجرس واضغط **+** للصقه يدويًا. طلب التحصيل بيفضل معلّق لحد تأكيد الدفع. تقدر تسترجع الطلبات من المحذوفات أو تحذفها نهائيًا.

[مشروع الآيفون ودليل التجربة](ios/APP_STORE.md) · [الخصوصية على الآيفون](docs/privacy-ios.html)

## مميزات أندرويد

### 📥 تسجيل تلقائي بالكامل
- بيقرا **رسايل البنك** ويطلع: اتخصم كام، **الرصيد الباقي**، من أنهي كارت، وعند مين. عربي وإنجليزي وأرقام عربية.
- بيقرا **إشعارات** التطبيقات اللي مابتدّيش API: InstaPay، Binance، Trust Wallet، RedotPay، Kast، Google Pay وSamsung Pay.
- كل رسالة وإشعار جديد بيتسجل لحظتها حتى والتطبيق مقفول، ومراجعة دورية كل 6 ساعات علشان مافيش حاجة تفوت.
- **بيفهم الرسايل اللي مش عمليات** ويتجاهلها: أكواد OTP والـATM السرية، بيانات الكارت الأونلاين، الإعلانات والعروض، رسايل الباقات.
- **مفيش تكرار**: نفس العملية من رسالة وإشعار بتتسجل مرة، والتحويل بين حساباتك مابيتحسبش مصروف ولا دخل.
- كل كروت وحسابات البنك العادية في نفس البنك = **حساب واحد** (كروت الائتمان بس لوحدها).

### 💰 فلوسك وحساباتك
- **إجمالي فلوسك** في كل الحسابات، وإجمالي لكل بنك أو محفظة، وكل كارت ورصيده.
- بنوك ومحافظ: CIB، الأهلي، بنك مصر، QNB، أي بنك تاني، InstaPay، فودافون/أورنج/e&/WE كاش، فوري.
- **حسابات بتضيفها بإيدك**: Binance، Trust Wallet، Visa، Mastercard، Meeza، Google Pay، Apple Pay، RedotPay، Kast، PayPal، Wise، Payoneer، أو أي اسم. بالمبلغ اللي معاك، وإشعاراتها بتتسجل عليها لوحدها.
- **كاش (جيبي)** حساب حقيقي، و«دفعت من أنهي حساب؟» فوق في الإضافة.
- **إخفاء حساب** بالكامل (مابيتحسبش وعملياته مابتظهرش)، ورجوعه في أي وقت.
- كروت الائتمان بتتعرف لوحدها: الحد المتاح مش فلوسك.

### 🗂️ العمليات والتصنيفات
- **فلتر قوي**: فترات جاهزة (النهاردة، الأسبوع من السبت، الشهر…)، يوم أو من-إلى، غرض، تصنيف، حساب، مصدر، مبلغ، بحث. وبتحفظ فلاترك.
- الدخل والمصروف منفصلين، والبيت والشغل والعربية والخروجات كل واحد **صندوق لوحده**.
- **تحديد وإخفاء**: حدد عمليات كتير وأخفيها من الحساب (مابتتحسبش خصم ولا إضافة) أو رجّعها أو انقلها لمصاريف الشركة.
- **تصنيفاتك وقواعدك**: ضيف تصنيفات، ثبّت غرض كل تصنيف، وقواعد بأكتر من جزء بتعدله وقت ما تحب.
- **قاعدة من الرسالة**: حدد جزء من رسالة العملية (`#` = أي رقم) وسمّيها وصنّفها، وتتطبق على اللي فات واللي جاي.

### 🏢 مصاريف الشركة
- اللي بتدفعه من جيبك للشغل: الإجمالي المستحق، الكمية وسعر الوحدة، وتفاصيل كل بند.
- **استرداد من الشركة**: تحويل الشركة يقفل المصاريف المستحقة لوحده (بيقترح أنهي مصاريف بتساوي المبلغ).
- **عهدة الشركة**: فلوس الشركة اللي دخلت حسابك مش دخل ليك، وبتتقارن بالمصاريف في «الصافي».
- **فاتورة PDF** باسم جيبك للطباعة، وملف **Excel (.xlsx)** للمحاسب بإجمالي بمعادلة، وكل فاتورة بتتحفظ برقمها (GBK-يوم-001) وتبحث بيه.
- مصاريف الشركة بتفضل في خانتها ومابتخلطش بالعمليات.

### 🛒 المخزون وقايمة الشرا
- **حاجات البيت متقسمة جاهز**: المطبخ، الأكل والشرب، اللحوم والفراخ والبانيه، النظافة والغسيل، الحمام، الرفاهية، وحاجات تانية. وتضيف تصنيفاتك.
- **علّم اللي خلص بلمسة**، وقايمة الشرا بتتبني لوحدها من اللي خلص، وبآخر سعر لكل حاجة.
- **صوّر الفاتورة**: عربي وإنجليزي وأرقام عربية، وبتتقرا على موبايلك من غير نت. تراجع الأصناف والأسعار وتعدّلها قبل الحفظ، ويقولك المجموع مطابق للفاتورة ولا لأ.
- **غالي ولا رخيص**: كل سعر جديد بيتقارن بآخر مرة جبت فيها نفس الحاجة، والحجم المختلف مابيتخلطش ("زيت 1 لتر" غير "زيت 2 لتر").

### 💵 المرتب
- اكتب اسم الشركة مرة واحدة، وأي تحويل منها يتسجل مرتب. بيتعلم يوم القبض لوحده وينبهك قبلها وبيقولك متأخر كام يوم.
- حد أدنى للمبلغ و«المبلغ ده بالظبط بس».

### 💱 العملات والدهب
- **سعر الدولار** بيتزامن لوحده (واليورو والإسترليني والريال والدرهم)، ومحوّل بين العملات، وتقدر تكتب سعرك بإيدك.
- اضغط على إجمالي فلوسك فيتحول بين **الجنيه والدولار** بحركة، وكل المبالغ تتغير معاه.
- **سعر الدهب بالجنيه**: عيار 24 و21 و18 و14، الجنيه الدهب، الأوقية، رسم لآخر الأيام، وآلة حاسبة لوزنك. بيتحدث أول بأول.

### 🎙️ سجّل بصوتك
- اتكلم بالمصري: «صرفت خمسمية في كارفور للبيت امبارح»، «ضيف في بينانس 100 دولار»، «اتخصم 250 من الفيزا»، «اتبعتلي 300 على ترست والت».
- بيفهم الأرقام بالكلام والوقت والغرض والحساب، وبيفهم جمل إنجليزية بسيطة كمان. تراجع وتحفظ بلمسة أو «احفظ على طول».

### 📊 تقارير وتحليل
- كشف الداخل والخارج، حسب الغرض والتصنيف، وحركة كل حساب، ومقارنة بالفترة اللي قبلها.
- 6 وكلاء تحليل: **المرتب، التصنيف، حارس الرصيد، صياد الاشتراكات، مراقب الميزانية، كاشف المصاريف الغريبة**.

### 🔒 النسخ الاحتياطي والتحديث
- **نسخة احتياطية** على Google Drive أو الموبايل، ومشاركتها، ونسخة تلقائية كل يوم، ورجوع منها بمعاينة.
- **ابدأ من جديد**: من أول الشهر أو مسح العمليات أو من الصفر، مع نسخة قبلها وزرار تراجع.
- **تحديث تلقائي** من GitHub بالبيانات سليمة: بيتأكد من الملف المنزّل، وله طريقة بديلة لو GitHub حدّد الطلبات.
- شاشة **«عن جيبك»** (من الإعدادات أو بالضغط على اسم التطبيق): أرقامك الحقيقية، المميزات، الوكلاء، الخصوصية، الإصدار والتحديث، وروابط الكود.
- عربي وإنجليزي من الإعدادات، مع حفظ الاختيار وتبديل اتجاه الواجهة والتاريخ وصيغة العملة. فاتح وداكن وتلقائي، وخط IBM Plex Sans Arabic.

---

## الخصوصية 🔐
- **بياناتك المالية على موبايلك بس.** مفيش حساب ولا سيرفر ولا تتبّع.
- **صورة الفاتورة** بتتقرا على الموبايل بـ Tesseract. لقطة الكاميرا بتتمسح بعد القراية، وصورة المعرض بتفضل زي ما هي في المعرض من غير ما التطبيق ياخد منها نسخة. مفيش صورة ولا نص بيطلع، ومفيش صلاحية كاميرا: التصوير بتطبيق الكاميرا بتاعك.
- النت بيُستخدم لـ: التحديثات من GitHub، ورسايل جيبك العامة، وسعر الدولار، وسعر الدهب. مفيش بيانات مالية بتطلع.
- الصلاحيات: قراءة SMS، قراءة الإشعارات (لازم تفعّلها من الإعدادات)، وإشعارات التطبيق.
- النسخة الاحتياطية ملف JSON بتحفظه في المكان اللي تختاره.

## التثبيت
1. نزّل `nabd.apk` من [آخر نسخة](https://github.com/WalidMahmoud101/geebak/releases/latest) وثبّته (اسمح بالتثبيت من المصدر).
2. افتح التطبيق وادي صلاحيات الرسايل، وفعّل «الوصول للإشعارات» لجيبك.
3. التحديثات بعد كده بتوصل من جوا التطبيق: كارت **«نزّل وثبّت»** في الرئيسية.

> التطبيق بيستخدم صلاحية SMS، فمش بيتنشر على Google Play بالشكل ده. وكل التحديثات بتتوقّع بنفس المفتاح فبياناتك بتفضل زي ما هي.

> **Apple Pay** مش بيبعت إشعارات لأندرويد، فعملياته بتتسجل بإيدك أو بالصوت.

## البناء من الكود
```bash
./gradlew assembleDebug        # APK للتجربة
./gradlew testDebugUnitTest    # الاختبارات (160+ اختبار، بيشغل Robolectric)
./gradlew assembleRelease      # APK موقّع
```
المتطلبات: JDK 17 وAndroid SDK 35.

**النشر:** زوّد `versionCode` و`versionName` في `app/build.gradle.kts`، اكتب الجديد في `RELEASE_NOTES.md`، وبعدين `./release.sh` (بيختبر ويبني وينشر release على GitHub).

## الهيكل
| المسار | الدور |
|---|---|
| `agents/MoneyParser.kt` | فهم رسايل البنوك والمحافظ (عربي/إنجليزي)، وتجاهل الـOTP والإعلانات |
| `agents/AgentEngine.kt` | المنسق: توزيع الرسايل، حذف التكرار، التحويلات الداخلية، الأرصدة، الشركة والعهدة |
| `agents/Agents.kt` · `Categorizer.kt` · `VoiceParser.kt` | الوكلاء (22)، التصنيف والقواعد، وفهم الكلام |
| `agents/ReceiptParser.kt` · `PriceCheck.kt` | فهم نص الفاتورة، وغالي ولا رخيص |
| `ingest/` | استقبال SMS والإشعارات، فحص الصندوق، المراجعة الدورية |
| `data/` | Room، الإعدادات، الفلتر، النسخ الاحتياطي، صافي الثروة وكشف الداخل والخارج |
| `util/` | العملات والدهب، الفاتورة وExcel، قراءة صور الفواتير، التحديث التلقائي |
| `ui/` | الواجهة بـ Jetpack Compose |
| `ui/i18n/` · `assets/ui_en.json` | ترجمة عرض الواجهة للإنجليزي؛ النص العربي هو المفتاح والبيانات المحفوظة لا تتغير |

**التقنيات:** Kotlin · Jetpack Compose (Material 3) · Room · WorkManager · Tesseract · Robolectric.

## الترخيص
[MIT](LICENSE) © 2026 Walid Elsayed: مفتوح المصدر، تقدر تستخدمه وتعدّل عليه وتوزّعه، مع الإبقاء على إشعار الحقوق. البرنامج بيتقدّم «زي ما هو» من غير ضمان، وانت المسؤول عن فلوسك وقراراتك.

المكتبات والخط والخدمات اللي جيبك بيستخدمها وتراخيصها كلها في [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md)، والخط تحت [SIL OFL 1.1](LICENSES/OFL-IBM-Plex-Sans-Arabic.txt). وفي التطبيق: الإعدادات ← عن جيبك ← التراخيص.

---

<div align="center">

اتعمل بحب في مصر 🇪🇬 · [الإبلاغ عن مشكلة](https://github.com/WalidMahmoud101/geebak/issues)

</div>

---

<a id="english"></a>

## English

### Geebak on iPhone

<div align="center">
<img src="docs/screenshots/ios/enhome.png" width="230" alt="Geebak on iPhone in Ocean Dark">
<img src="docs/screenshots/ios/enactivity.png" width="230" alt="iPhone transactions with monthly totals">
<img src="docs/screenshots/ios/ensettings.png" width="230" alt="Language options in Geebak on iPhone">
</div>

In build 8, tap the globe on Home to switch between Arabic and English. To follow the iPhone language, choose **Settings → App language → Use device language**. Search inventory for “tomatoes” or “طماطم” to find the same item.

Open an account to review its activity, or open an entry in Reports to edit it. Company invoices can include selected, outstanding or all expenses in the chosen currency.

In **Settings → Agents & Shortcuts**, choose an account for a specific source or keep review mode. Pass message or notification text to **Import bank message into Geebak** or **Import InstaPay notification into Geebak** in Shortcuts. If an automation cannot supply the alert body, tap **+** under the bell and paste the text. Collect requests stay pending until payment is confirmed. Trash supports restoration and permanent deletion.

[iOS source and testing notes](ios/APP_STORE.md) · [iOS privacy](docs/privacy-ios.html)

### Android

Geebak for Android supports Arabic and English. It reads bank and wallet SMS and supported app notifications, records transactions automatically, and helps you track balances, company reimbursements, household supplies, exchange rates, and gold prices. You can switch the interface language in **Settings → Language**; the choice is saved, and the layout changes between right-to-left and left-to-right.

### English interface preview

<div align="center">
<img src="docs/screenshots/english/home.png" width="230" alt="Geebak home screen in English">
</div>

> The screenshot uses sample data. User-entered merchant names remain in the language in which they were saved. The gallery above shows more app screens in Arabic.

### Automatic capture

- Reads Arabic and English bank and wallet SMS, including Arabic numerals, to identify the amount, remaining balance, card, and merchant.
- Reads notifications from supported apps that do not provide an API, including InstaPay, Binance, Trust Wallet, RedotPay, Kast, Google Pay, and Samsung Pay.
- Captures new messages and notifications while the app is closed and checks again every six hours.
- Ignores non-transaction messages such as one-time codes, card verification details, promotions, and mobile-plan messages.
- Deduplicates transactions reported by both SMS and notification. Transfers between your own accounts do not count as income or spending.
- Groups ordinary cards and bank accounts from the same bank; credit cards remain separate.

### Money and accounts

- See your total balance, totals by bank or wallet, and individual card balances.
- Supports CIB, National Bank of Egypt, Banque Misr, QNB, other banks, InstaPay, Vodafone/Orange/e&/WE Cash, and Fawry.
- Add balances manually for Binance, Trust Wallet, Visa, Mastercard, Meeza, Google Pay, Apple Pay, RedotPay, Kast, PayPal, Wise, Payoneer, or a custom account. Supported notifications can then be linked to those accounts.
- Cash is a real account. Choose the paying account when adding a transaction.
- Hide an account, exclude it and its transactions from totals, and restore it later.
- Credit limits are shown separately and are not counted as your money.

### Transactions and categories

- Filter by preset periods, a single day or date range, purpose, category, account, source, amount, or text. Save filters for later.
- Keep income and spending separate, with distinct views for home, work, car, outings, and personal spending.
- Select multiple transactions to hide, restore, or move eligible expenses to company expenses.
- Add your own categories and classification rules. A rule can use multiple message parts; `#` matches any number.
- Apply new rules to both past and future transactions.

### Company expenses and reimbursements

- Track work purchases paid from your own pocket, including quantity, unit price, and outstanding amount.
- Match a company transfer against pending expenses to settle reimbursements.
- Track company money held in your account separately from personal income and compare it with expenses in the net balance.
- Create a printable Geebak PDF invoice and an Excel `.xlsx` file with a formula-based total. Saved invoices have searchable numbers such as `GBK-day-001`.
- Company expenses remain in their own section instead of mixing with personal transactions.

### Household inventory and shopping

- Start with household sections for kitchen supplies, food, meat and poultry, cleaning, bathroom items, and more; add your own sections.
- Mark an item as finished to build a shopping list automatically, using its last known price.
- Scan Arabic or English receipts on the phone without an internet connection. Review and correct items and prices before saving; Geebak checks whether the sum matches the receipt.
- Compare a new price with the last purchase. Different sizes stay separate, such as one-litre and two-litre oil.

### Salary, currencies, gold, and voice

- Enter your employer once to recognise salary transfers. Geebak learns the usual payday, warns before it, and shows when payment is late. Set a minimum or exact salary amount if needed.
- Sync USD, EUR, GBP, SAR, and AED rates, convert currencies, or enter a rate manually. Tap your total balance to switch its display between EGP and USD.
- See Egyptian-pound gold estimates for 24K, 21K, 18K, and 14K, the gold pound and ounce, a recent price chart, and a weight calculator.
- Add transactions by voice in Egyptian Arabic or with basic English phrases, then review and save them or enable automatic saving.

### Reports, backup, and updates

- Review cash flow, spending by purpose and category, account activity, and comparisons with the previous period.
- Analysis agents cover salary, categorisation, low balances, subscriptions, budgets, and unusual spending.
- Back up to a location on your phone or Google Drive, share the backup, schedule daily backups, and preview data before restoring.
- Start a new period, clear transactions, or reset all data, with a backup and undo option.
- Receive signed updates from GitHub without erasing app data. The **About Geebak** screen shows your own stats, features, privacy details, version, updates, and source links.
- Choose Arabic or English, light or dark appearance, or follow the system theme.

### Privacy

- **Financial data stays on your phone.** There is no account, server-side financial store, or tracking.
- Receipt images are read locally with Tesseract. A temporary camera capture is deleted after reading; a gallery image remains in your gallery and is not copied into the app. No receipt image or extracted text is uploaded.
- Internet access is used for GitHub updates, public Geebak messages, exchange rates, and gold prices. Financial records are not sent with those requests.
- Permissions cover SMS, optional notification access for automatic capture, and app notifications.
- Backups are JSON files stored wherever you choose.

### Install

1. Download `nabd.apk` from the [latest GitHub release](https://github.com/WalidMahmoud101/geebak/releases/latest) and allow installation from that source.
2. Open Geebak, grant SMS access, and enable notification access if you want automatic notification capture.
3. Future versions appear in the app as a **Download and install** update card.

Geebak uses SMS access and is not distributed through Google Play in this form. Updates use the same signing key, so installing a new version over the old one keeps your data. Apple Pay does not send Android notifications; enter those transactions manually or by voice.

### Build from source

```bash
./gradlew assembleDebug       # Debug APK
./gradlew testDebugUnitTest   # 160+ tests, including Robolectric
./gradlew assembleRelease     # Signed release APK
```

Requires JDK 17 and Android SDK 35. To publish a new release, increase `versionCode` and `versionName` in `app/build.gradle.kts`, update `RELEASE_NOTES.md`, then run `./release.sh`.

| Path | Purpose |
|---|---|
| `agents/` | Message parsing, transaction matching, classification, voice input, and analysis agents |
| `ingest/` | SMS and notification capture, inbox scan, and periodic checks |
| `data/` | Room database, settings, filters, backups, and financial summaries |
| `util/` | Currencies, gold, invoices, OCR, update handling, and exports |
| `ui/` | Jetpack Compose interface |
| `ui/i18n/` and `assets/ui_en.json` | English display translations; saved financial data is unchanged |

**Stack:** Kotlin · Jetpack Compose (Material 3) · Room · WorkManager · Tesseract · Robolectric.

### License

[MIT](LICENSE) © 2026 Walid Elsayed. You may use, modify, and redistribute the source while keeping the copyright notice. The software is provided as-is; you are responsible for your financial records and decisions. See [third-party licenses](THIRD_PARTY_LICENSES.md), the [IBM Plex Sans Arabic font license](LICENSES/OFL-IBM-Plex-Sans-Arabic.txt), or **Settings → About Geebak → Licenses** in the app.

<div align="center">

Made with care in Egypt 🇪🇬 · [Report an issue](https://github.com/WalidMahmoud101/geebak/issues)

</div>
