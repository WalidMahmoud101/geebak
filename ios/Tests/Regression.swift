import Foundation

// Run from the repository root using ios/Tests/run.sh.
@main struct Regression {
    static func main() throws {
        try bilingualAndAndroidChecks()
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
            v.transactions.count == 1 && v.insights.first?.resolved == true
                && v.accounts[0].balance == Decimal(string: "1340.01")!)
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
        // Deleting from Company must also update the persisted ledger, exactly once.
        v.remove(expense.id)
        v.remove(expense.id)
        let afterDeletion = try Ledger.decode(JSONEncoder().encode(v))
        precondition(afterDeletion.visibleEntries.filter(\.company).isEmpty)
        precondition(afterDeletion.accounts[0].balance == 812.57)
        precondition(afterDeletion.invoices.first?.lines.first?.total == expense.amount)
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
        // Build 6. Exercise migration, account visibility and the underlying posting rules.
        let archived5 =
            #"{"magic":"geebak-ios-backup","format":1,"accounts":[],"budgets":[],"transactions":[],"stockPrices":[],"insights":[],"prefs":{"autoRates":false,"voiceAuto":false,"taxonomy":{"purposes":{},"custom":[],"rules":[]},"autoAccounts":{},"low":500,"premium":0,"disabled":[],"salary":{"amount":0,"day":0,"payer":"","exact":false},"large":5000,"employee":"","filters":{},"company":"","goldHistory":{},"rates":{}},"stockItems":[],"invoices":[]}"#
        let migrated = try Ledger.decode(Data(archived5.utf8))
        precondition(migrated.visibleEntries.isEmpty)
        var check = try Ledger.decode(Data(old.utf8))
        var first = check.draft(company: true)
        first.amount = 20
        check.save(first)
        var second = check.draft(company: true)
        second.amount = 44
        check.save(second)
        var pay = check.draft(.income)
        pay.amount = 64
        check.save(pay)
        let before = check.accounts[0].balance
        precondition(check.settlements(for: pay).count == 2)
        check.reconcile(pay.id)
        precondition(
            check.accounts[0].balance == before && check.transactions[2].excluded == true
                && check.transactions[0].reimbursedAt != nil)
        var settled = check
        settled.remove(first.id)
        let payment = settled.transactions.first { $0.id == pay.id }
        precondition(payment?.linkedIDs == [second.id])
        precondition(settled.accounts[0].balance == before + first.amount)
        settled.remove(pay.id)
        precondition(settled.transactions.first?.reimbursedAt == nil)
        check.setHidden(1, true)
        precondition(check.visibleAccounts.isEmpty && check.visibleEntries.isEmpty && check.accounts.count == 1)
        let roundTrip = try Ledger.decode(JSONEncoder().encode(check))
        precondition(roundTrip.visibleEntries.isEmpty)
        check.setHidden(1, false)
        precondition(check.visibleEntries.count == 3)
        var top = check.draft(.income)
        top.amount = 20
        top.purpose = "HOME"
        check.save(top)
        precondition(top.topUp)
        var filter = TxnFilter()
        filter.multiAccounts = [1, 2]
        filter.multiPurposes = ["HOME", "CAR"]
        precondition(filter.apply(check.visibleEntries).map(\.id) == [top.id])
        filter.realIncome = true
        precondition(filter.apply(check.visibleEntries).isEmpty)
        filter.period = 5
        let saturday = filter.bounds()!.lowerBound
        precondition(Calendar.current.component(.weekday, from: saturday) == 7)
        filter.period = 6
        precondition(filter.shifted(-1).bounds()!.upperBound == filter.bounds()!.lowerBound)
        precondition(spokenDigits("دفعت ألف وميتين وخمسين جنيه") == "دفعت 1250 جنيه")
        precondition(spokenDigits("ألفين ونص") == "2500")
        precondition(spokenDigits("تلات تلاف") == "3000")
        var imported = try Ledger.decode(Data(old.utf8))
        imported.ingest(
            text: "InstaPay You have received 95.25 EGP from test@instapay", date: now, id: UUID(), trusted: false)
        imported.prefs.autoAccounts["instapay"] = 1
        precondition(imported.pendingAuto(imported.insights[0]))
        imported.applyRepairs([1], [])
        imported.applyRepairs([1], [])
        precondition(imported.transactions.count == 1 && imported.accounts.first?.balance.raw == "185.26")
        imported.transactions[0].amount = 52
        precondition(imported.repairCandidates.count == 1)
        imported.transactions[0].amountEdited = true
        precondition(imported.repairCandidates.isEmpty)
        let rule = UserRule(k: "purchase #", c: "بقالة", p: "HOME", x: ["test@instapay"])
        precondition(imported.recategorized(rule).first?.category == "بقالة")
        let rows = [["Item", "Price"], ["سكر & شاي", "10.50"], ["=1+1", "12.57"]]
        print(try SharedFile.make("Geebak", "xlsx", rows, numeric: [1]).url.path)
        print(try SharedFile.make("Geebak", "csv", rows, numeric: [1]).url.path)
        let example = SharedFile.workbook(
            [["A", "B", "C", "D", "E"], ["a", "b", "2", "3", "6"], ["", "", "", "", "6"]], numeric: [2, 3, 4],
            invoice: true)
        precondition(example.range(of: Data("<f>SUM(E2:E2)</f>".utf8)) != nil)
        precondition(android.agents.count == 15 && android.rules.count == 17 && android.catalog.count == 19)
    }

    static func bilingualAndAndroidChecks() throws {
        let defaults = UserDefaults.standard
        let original = defaults.string(forKey: "language")
        defer { defaults.set(original, forKey: "language") }
        let products = android.catalog.values.flatMap { $0 }
        defaults.set("en", forKey: "language")
        precondition(products.count == 391)
        for name in products + Array(android.catalog.keys) + categories + [advance, returned, used, "حاجات تانية"] {
            precondition(!T(name).matches(#"\p{Arabic}"#), name)
        }
        for name in products { precondition(StockNames.canonical(StockNames.display(name)) == name, name) }
        var ledger = Ledger()
        ledger.stockItems = [
            StockItem(id: 1, name: "طماطم بلدي", key: "طماطم بلدي", category: "الفواكه والخضروات", isOut: false)
        ]
        precondition(ledger.stockMatch("Local tomatoes")?.id == 1)
        ledger.addCatalogItem("Local tomatoes", category: "الفواكه والخضروات", shopping: true)
        ledger.addCatalogItem("طماطم بلدي", category: "الفواكه والخضروات", shopping: false)
        precondition(ledger.stockItems.count == 1 && !ledger.stockItems[0].isOut)
        precondition(ledger.stockedKeys.contains("طماطم بلدي".key))
        let notice = Insight(
            id: 1, agentId: "budget", title: "", body: "استهلاك الميزانية · 80 / 100 EGP",
            timestamp: 0, dedupKey: "budget|0|HOME|80")
        precondition(notice.displayTitle == "Home · 80%" && notice.displayBody.hasPrefix("Budget used"))
        defaults.set("ar", forKey: "language")
        precondition(notice.displayTitle == "البيت · 80%" && notice.displayBody == notice.body)
        precondition(StockNames.matches("طماطم بلدي", "tomatoes") && StockNames.matches("Local tomatoes", "طماطم"))
        precondition(StockNames.display("Local tomatoes") == "طماطم بلدي")
        precondition(StockNames.display("My recipe") == "My recipe")
        precondition(Date.androidDay(0)!.geebakDate(date: .long, time: .omitted).contains("يناير"))

        let saved =
            #"[{"name":"Work","period":"CUSTOM","from":20000,"to":20001,"dir":"OUT","purposes":["WORK"],"categories":["بقالة"],"accounts":[1,-1],"sources":["MANUAL"],"min":50.25,"max":51,"company":true,"query":"groceries work"},{"name":"May","period":"MONTH","month":"2026-05"},{"name":"Bad","period":"UNKNOWN"}]"#
        let settings: [String: Any] = [
            "saved_filters": ["t": "s", "v": saved], "usd_rate": ["t": "f", "v": 50.25],
            "gold_history": ["t": "s", "v": #"{"20000":2345.67,"invalid":11}"#],
        ]
        let backup: [String: Any] = [
            "format": 1, "magic": "nabd-backup", "accounts": [], "transactions": [], "settings": settings,
        ]
        let db = try Ledger.decode(JSONSerialization.data(withJSONObject: backup))
        let prefs = db.prefs
        precondition(prefs.filters.count == 2 && prefs.filters["May"]?.period == 0)
        precondition(Calendar.current.component(.month, from: prefs.filters["May"]!.month) == 5)
        precondition(prefs.goldHistory == [String(Date.androidDay(20000)!.ms): Decimal(string: "2345.67")!])
        let f = prefs.filters["Work"]!
        var first = db.draft(company: true)
        first.timestamp = Date.androidDay(20001)!.offset(23, .hour).ms
        first.category = "بقالة"
        first.amount = 1
        first.currency = "USD"
        precondition(f.accepts(first, prefs: prefs))
        var second = first
        second.id = 2
        second.reimbursedAt = Date.now.ms
        second.amount = 1.25
        var personal = first
        personal.id = 3
        personal.reimbursable = false
        let list = [first, second, personal]
        precondition(f.apply(list, prefs: prefs).map(\.id) == [1])
        precondition(InvoiceScope.selected.entries(list, selection: [2, 3]).map(\.id) == [2])
        precondition(InvoiceScope.outstanding.entries(list, selection: []).map(\.id) == [1])
        let both = InvoiceScope.all.entries(list, selection: [])
        let invoice = try ledger.createInvoice(both, company: "Test", employee: "", scope: .all)
        precondition(invoice.total == 2.25 && invoice.itemCount == 2 && invoice.lines.last?.reimbursed == true)
        second.currency = "EGP"
        let bad = try? ledger.createInvoice([first, second], company: "Test", employee: "")
        precondition(bad == nil && ledger.invoices.count == 1)
        ledger.prefs = prefs
        ledger.accounts = [
            Account(id: 1, name: "One", balance: 1, currency: "USD", agentId: "nbe"),
            Account(id: 2, name: "Two", balance: 2.25, currency: "EGP", agentId: "nbe"),
            Account(id: 3, name: "Credit", balance: 200, currency: "EGP", isCredit: true, agentId: "nbe"),
            Account(id: 4, name: "Unknown", balance: 300, currency: "EUR", agentId: "nbe"),
            Account(
                id: 5, name: "Other", balance: 10, currency: "EGP", agentId: "other_banks", accountKey: "TestEG-1234"),
            Account(
                id: 6, name: "Other", balance: 20, currency: "EGP", agentId: "other_banks", accountKey: "TestBank-5555"),
        ]
        precondition(ledger.displayEquivalent(100.50, "EGP", "USD") == 2)
        precondition(ledger.displayEquivalent(2, "USD", "EGP") == 100.50)
        precondition(ledger.displayEquivalent(2, "EUR", "EGP") == nil)
        precondition(ledger.displayEquivalent(2, "USD", "AUTO") == nil)
        precondition(ledger.displayEquivalent(2, "EGP", "EGP") == nil)
        let groups = ledger.institutions
        precondition(groups.count == 2 && groups[0].total == 52.5 && groups[0].counted == 2 && groups[1].total == 30)
        let restored = try Ledger.decode(JSONEncoder().encode(ledger))
        precondition(restored.prefs.filters["Work"] == f && restored.invoices[0].total == 2.25)
    }
}
