import Foundation

// Run from the repository root using ios/Tests/run.sh.
@main struct Regression {
    static func main() throws {
        let old =
            #"{"magic":"geebak-ios-backup","format":1,"accounts":[{"id":1,"name":"Test","balance":90.01,"currency":"EGP"}],"transactions":[]}"#
        var v = try Ledger.decode(Data(old.utf8))
        let now = Date.now
        let request = "InstaPay\nYou sent a collect request for 1,250.00 EGP to example@instapay"
        let credit = "InstaPay\nYou have received 1250.00 EGP from example@instapay"
        v.prefs.autoAccounts = ["instapay": 1, "vodafone_cash": 1, "nbe": 1]
        v.ingest(text: request, date: now, id: UUID(), trusted: true)
        precondition(v.insights.first?.waiting == true && v.transactions.isEmpty)
        v.ingest(text: credit, date: now.addingTimeInterval(10), id: UUID(), trusted: true)
        precondition(
            v.transactions.count == 1 && v.insights.first?.resolved == true && v.accounts[0].balance == Decimal(string: "1340.01")!)
        v.ingest(
            text: "NBE تم إضافة تحويل لحظي لحسابكم رقم 4321 بمبلغ 1250.00 جم", date: now.addingTimeInterval(19),
            id: UUID(), trusted: true)
        precondition(v.transactions.count == 1 && v.insights.last?.waiting == true)
        v.ingest(
            text: "VF-Cash\nرصيد حسابك في فودافون كاش الحالي 812.57 جنيه./", date: now.addingTimeInterval(60),
            id: UUID(), trusted: true)
        precondition(v.accounts[0].balance == 812.57 && v.transactions.count == 1)
        let out = Capture("تم خصم ١٢٫٥٠ جنيه من رصيدك. الرصيد الحالي ٨١٢٫٥٧ جنيه.")
        precondition(out.amount == 12.5 && out.balance == 812.57 && out.direction == .expense)
        precondition(Capture("Your collect request was paid 5.50 EGP").direction == .income)
        precondition(Capture("You paid a collect request of 5.50 EGP").direction == .expense)
        precondition(Capture("You have received a collect request of 5.50 EGP").request)
        precondition(Capture("وصلك طلب دفع ٥٠ جنيه").request)
        precondition(Capture("OTP 1234 for purchase 400 EGP").blocked)
        precondition(Capture("Transaction failed. You paid 500 EGP").blocked)
        precondition(Capture("CIB purchase USD 12.99 Balance USD 6.05").currency == "USD")
        precondition(Capture("EGP 10.50 EGP 100.00").uncertain)
        precondition(decimal("١٬٢٣٤٫٥٦") == Decimal(string: "1234.56") && decimal("٣,٥٠") == 3.5)
        var expense = v.draft(company: true)
        expense.timestamp = now.addingTimeInterval(65).ms
        expense.amount = 9.99
        expense.quantity = 3
        v.save(expense)
        expense.amount = 12.57
        v.save(expense)
        precondition(v.accounts[0].balance == 800 && v.transactions.count == 2)
        let invoice = try v.createInvoice([expense], company: "Demo", employee: "Test")
        precondition(
            invoice.lines[0].unit == Decimal(string: "4.19") && v.settleIDs([expense], limit: 12.57) == [expense.id])
        v.remove(expense.id)
        precondition(v.accounts[0].balance == 812.57)
        v.stockSave(
            StockItem(id: 1, name: "سكّر", key: "سكر", category: "المطبخ", isOut: false, quantity: 2), price: 38.5,
            qty: 2, shop: "Store", date: now, receipt: true)
        precondition(v.stockMatch("سكر") != nil && v.history(1).first?.price == 38.5)
        v.budgets = [Budget(category: "HOME", limit: Decimal(string: "555.55")!)]
        let restored = try Ledger.decode(JSONEncoder().encode(v))
        precondition(
            restored.invoices.count == 1 && restored.budgets[0].limit == Decimal(string: "555.55")
                && restored.insights.count == 4)
        let androidBackup = old.replacingOccurrences(of: "geebak-ios-backup", with: "nabd-backup")
        var a = try Ledger.decode(Data(androidBackup.utf8))
        a.ingest(text: "InstaPay You have received 100.50 EGP", date: now, id: UUID(), trusted: true)
        precondition(a.transactions.isEmpty && a.insights.first?.waiting == true)
        let rows = [["Item", "Price"], ["سكر & شاي", "10.50"], ["=1+1", "12.57"]]
        print(try SharedFile.make("Geebak", "xlsx", rows, numeric: [1]).url.path)
        print(try SharedFile.make("Geebak", "csv", rows, numeric: [1]).url.path)
        precondition(android.agents.count == 15 && android.rules.count == 17 && android.catalog.count == 19)
    }
}
