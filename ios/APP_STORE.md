# Geebak for iOS

Open `Geebak.xcodeproj` using the Geebak scheme. Keep the Android source tree alongside the iOS project. The Xcode target shares the original WAV files in `app/src/main/res/raw`. Run `python3 ios/Tools/AndroidData.py` from the repository root after changing the Android catalog, agent keywords, classification rules or translations. Run `ios/Tests/run.sh` on macOS for the ledger, alert and export tests.

## تجربة البناء ٨

- من الرئيسية اضغط على 🌐 للتبديل بين العربية والإنجليزية. من الإعدادات اختار لغة الجهاز لو حابب ترجع للوضع التلقائي. جرّب البحث عن «طماطم» و«tomatoes» في الكتالوج.
- من الدهب والعملات اختار العملة الأصلية أو الجنيه أو الدولار. المبالغ المحوّلة بتظهر مع الأصلية لو سعر الصرف متاح.
- افتح بنك فيه أكتر من حساب واختار واحد علشان تراجع حركته. تقرير الحسابات يشمل التحويلات ومصاريف الشركة. تقدر تفتح العملية من التقرير وتعدّلها.
- في الشركة اختار بنود الفاتورة من المحدد أو المستحق أو الكل، وراجع الإجمالي قبل التأكيد. النسخة المحفوظة بتحتفظ بالمبالغ وقت الإصدار.
- استرجاع نسخة أندرويد بيستبدل السجل الحالي، وبيستورد كمان الفلاتر المحفوظة وسجل أسعار الدهب. خُد نسخة احتياطية قبل الاسترجاع.

## Trying build 8

Use the globe on Home to switch languages. Settings also offers the device language. Try both “tomatoes” and “طماطم” in the catalogue. In Gold & currencies, choose Original, EGP or USD. Estimates appear alongside original amounts when rates are available. Open a bank group and select an account. The Accounts tab in Reports includes transfers and company expenses separately from personal totals. Expand a group to edit an entry. In Company, preview selected, outstanding or all expenses in the chosen currency before issuing an invoice.


1. Add a cash or bank account. Enter a decimal amount and edit it. Check the difference against the balance. The eye control hides amounts on the dashboard and reports.
2. Open Company, add an expense, select it, then create an invoice. Reopen the invoice from the saved list and try PDF, printing and Excel. A saved invoice preserves the amounts at issuance.
3. Open Inventory and scan or select a receipt. Check names, quantities and prices before saving. This changes inventory only. Voice entry also allows typed input.
4. Create a Shortcuts automation that passes message text to **Import alert into Geebak**. Supply the sender in the optional field, for example VF-Cash. Use a separate automation for InstaPay if the Shortcuts trigger on the device offers the notification body. No direct access to another app’s inbox is required. A trigger that supplies no text cannot record a transaction.
5. Open the bell and check the pending request. Review mode is the default. To enable automatic posting, map the source to the real account under **Settings → Agents & Shortcuts**. If protected data is available, the import action attempts processing immediately. Otherwise alerts wait locally until Geebak opens. Potential duplicates and ambiguous messages require review. Test only with fictional text and a test ledger.

6. In Shortcuts, the two dedicated actions are **Import bank message into Geebak** and **Import InstaPay notification into Geebak**. The original generic action remains available. The bell opens **Review and repair**, which works on already imported text. Select individual changes and review the amounts before applying.
7. Open a monthly pocket from Home to see the matching entries. Under Reports try This week (Saturday start), multiple account or purpose filters and Compare with previous period. Hide and restore an account to check its activity is included only while visible.
8. Match an existing company payment against outstanding expenses in the same currency. Review the proposal and confirm to reclassify the transfer without adding another deposit. An Excel invoice contains a total formula.
9. Under Settings open **Daily backups & reset**. Enabling this stores up to seven daily snapshots locally, on opening the app. Recovery copies made before reset or restore are separate. Review and delete them individually as needed. Permanent erasure in Settings removes all internal snapshots.

The iOS target does not scan historical phone messages, observe other applications directly, install APK updates or configure Android backup locations. Detection depends on the text passed by the user’s automation. Receipts use Vision and editable review. Voice input uses Speech. Running the model tests does not exercise real device notifications, microphone access, printing or camera quality.

iOS reads format 1 iOS and Android JSON backups including accounts, transactions, budgets, inventory, price history, invoices, alerts, saved filters, gold price history and selected preferences. Export a backup before restoring. Restore replaces the current ledger. iOS exports are intended for iOS. Device permissions, Android system integrations, theme and Shortcuts automations are configured separately.

## App Store Connect

- Select your Apple Developer team in Xcode and register the bundle identifier (`com.nabd.money.ios` is the project default). Create the matching App Store Connect app record before archiving. Use the Organizer to validate and distribute the signed archive to TestFlight, then submit the selected build for review.
- Enter the [iOS privacy policy](https://walidmahmoud101.github.io/geebak/privacy-ios.html) and a monitored [support URL](https://github.com/WalidMahmoud101/geebak/issues). Verify the public policy URL before submission. The project includes a privacy manifest for local UserDefaults. Confirm the privacy answers for the distributed build. The current app has no account, analytics SDK, tracking, or developer collection of the ledger.
- Supply actual iPhone and iPad screenshots using fictional sample data, the app description, age rating, contact details, availability, and export compliance answers. Complete trader status if distributing in the EU. App Review makes the acceptance decision.
- Suggested description. Track money across accounts, edit transactions, and manage company expenses and reimbursements. Review alerts from Shortcuts, scan receipts and export reports.
- Review notes. No login is needed. Add a sample account, then add or edit a transaction and try marking a company expense reimbursed. The app is a budgeting ledger. It does not move money or connect to banks. Users can configure Shortcuts imports. Voice, camera and notifications are optional.
- Apple references. [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), [SDK requirements](https://developer.apple.com/support/upcoming-requirements/), [privacy details](https://developer.apple.com/app-store/app-privacy-details/), and [message filtering limits](https://developer.apple.com/documentation/identitylookup/sms-and-mms-message-filtering).
