# Geebak for iOS

Open `Geebak.xcodeproj` using the Geebak scheme. Keep the Android source tree alongside the iOS project. The Xcode target shares the original WAV files in `app/src/main/res/raw`. Run `python3 ios/Tools/AndroidData.py` from the repository root after changing the Android catalog, agent keywords, classification rules or translations. Run `ios/Tests/run.sh` on macOS for the ledger, alert and export tests.

## Trying build 5

1. Add a cash or bank account. Enter a decimal amount and edit it. Check the difference against the balance. The eye control hides amounts on the dashboard and reports.
2. Open Company, add an expense, select it, then create an invoice. Reopen the invoice from the saved list and try PDF, printing and Excel. A saved invoice preserves the amounts at issuance.
3. Open Inventory and scan or select a receipt. Check names, quantities and prices before saving. This changes inventory only. Voice entry also allows typed input.
4. Create a Shortcuts automation that passes message text to **Import alert into Geebak**. Supply the sender in the optional field, for example VF-Cash. Use a separate automation for InstaPay if the Shortcuts trigger on the device offers the notification body. No direct access to another app’s inbox is required. A trigger that supplies no text cannot record a transaction.
5. Open the bell and check the pending request. Review mode is the default. To enable automatic posting, map the source to the real account under **Settings → Agents & Shortcuts**. Alerts are processed when the app is active. Potential duplicates and ambiguous messages require review. Test only with fictional text and a test ledger.

iOS reads format 1 iOS and Android JSON backups including accounts, transactions, budgets, inventory, price history, invoices, alerts and selected preferences. Export a backup before restoring. Restore replaces the current ledger. iOS exports are intended for iOS. Device permissions, Android system integrations, theme and Shortcuts automations are configured separately.

## App Store Connect

- Select your Apple Developer team in Xcode and register the bundle identifier (`com.nabd.money.ios` is the project default). Create the matching App Store Connect app record before archiving. Use the Organizer to validate and distribute the signed archive to TestFlight, then submit the selected build for review.
- Enter the [iOS privacy policy](https://walidmahmoud101.github.io/geebak/privacy-ios.html) and a monitored [support URL](https://github.com/WalidMahmoud101/geebak/issues). Verify the public policy URL before submission. The project includes a privacy manifest for local UserDefaults. Confirm the privacy answers for the distributed build. The current app has no account, analytics SDK, tracking, or developer collection of the ledger.
- Supply actual iPhone and iPad screenshots using fictional sample data, the app description, age rating, contact details, availability, and export compliance answers. Complete trader status if distributing in the EU. App Review makes the acceptance decision.
- Suggested description. Track money across accounts, edit transactions, and manage company expenses and reimbursements. Review alerts from Shortcuts, scan receipts and export reports.
- Review notes. No login is needed. Add a sample account, then add or edit a transaction and try marking a company expense reimbursed. The app is a budgeting ledger. It does not move money or connect to banks. Users can configure Shortcuts imports. Voice, camera and notifications are optional.
- Apple references. [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), [SDK requirements](https://developer.apple.com/support/upcoming-requirements/), [privacy details](https://developer.apple.com/app-store/app-privacy-details/), and [message filtering limits](https://developer.apple.com/documentation/identitylookup/sms-and-mms-message-filtering).
