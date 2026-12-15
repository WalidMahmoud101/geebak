# Geebak for iOS

Open `Geebak.xcodeproj` and select the shared Geebak scheme. This first iOS release supports an on-device ledger, balances by currency, transaction editing, company expenses and reimbursements, bilingual screens, and JSON backups. It imports accounts and transactions from Android backups. iOS exports restore into iOS. An Android backup can also contain inventory, invoices and other settings that this iOS version does not import.

## App Store Connect

- Select your Apple Developer team in Xcode and register the bundle identifier (`com.nabd.money.ios` is the project default). Create the matching App Store Connect app record before archiving. Use the Organizer to validate and distribute the signed archive to TestFlight, then submit the selected build for review.
- Enter the [iOS privacy policy](https://walidmahmoud101.github.io/geebak/privacy-ios.html) and a monitored [support URL](https://github.com/WalidMahmoud101/geebak/issues). Verify the public policy URL before submission. The project includes a privacy manifest for local UserDefaults. Confirm the privacy answers for the distributed build. The current app has no account, analytics SDK, tracking, or developer collection of the ledger.
- Supply actual iPhone and iPad screenshots using fictional sample data, the app description, age rating, contact details, availability, and export compliance answers. Complete trader status if distributing in the EU. App Review makes the acceptance decision.
- Suggested description. Track money across accounts, edit transactions, and manage company expenses and reimbursements. Use local entry or import the accounts and transactions from a Geebak backup.
- Review notes. No login is needed. Add a sample account, then add or edit a transaction and try marking a company expense reimbursed. The app is a budgeting ledger. It does not move money or connect to banks. Data entry and backup import are initiated by the user.
- Apple references. [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), [SDK requirements](https://developer.apple.com/support/upcoming-requirements/), [privacy details](https://developer.apple.com/app-store/app-privacy-details/), and [message filtering limits](https://developer.apple.com/documentation/identitylookup/sms-and-mms-message-filtering).
