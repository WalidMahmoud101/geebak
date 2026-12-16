import Foundation

var arabic: Bool {
    switch UserDefaults.standard.string(forKey: "language") {
    case "ar": return true
    case "en": return false
    default: return Bundle.main.preferredLocalizations.first == "ar"
    }
}
func L(_ ar: String, _ en: String) -> String { arabic ? ar : en }
func T(_ key: String) -> String {
    arabic ? key : (android.translations[key] ?? key)
}
struct AndroidData: Decodable {
    struct Rule: Decodable {
        var category, purpose: String
        var words: [String]
    }
    var rules: [Rule]
    var agents: [String: [String]]
    var catalog: [String: [String]]
    var translations: [String: String]
}
let android: AndroidData = {
    let url =
        Bundle.main.url(forResource: "AndroidData", withExtension: "json")
        ?? URL(fileURLWithPath: "ios/Geebak/AndroidData.json")
    return (try? JSONDecoder().decode(AndroidData.self, from: Data(contentsOf: url)))
        ?? AndroidData(rules: [], agents: [:], catalog: [:], translations: [:])
}()
let currencies = ["EGP", "USD", "USDT", "EUR", "GBP", "SAR", "AED"]
let purposes = ["HOME", "WORK", "CAR", "OUTING", "PERSONAL", "OTHER"]
func purposeName(_ key: String) -> String {
    let labels =
        arabic
        ? ["البيت", "الشغل", "العربية", "الخروجات", "شخصي", "أخرى"]
        : ["Home", "Work", "Car", "Outings", "Personal", "Other"]
    return labels[purposes.firstIndex(of: key) ?? 5]
}
let refund = "استرداد مصاريف الشركة"
let transfer = "تحويل بين حساباتي"
let advance = "عهدة من الشركة"
let returned = "رد للشركة"
let used = "خصم من العهدة"
let categories = [
    "بقالة", "فواتير", "إيجار", "مصروف البيت", "وقود", "صيانة عربية", "مطاعم وكافيهات", "ترفيه", "مواصلات", "اشتراكات",
    "أدوات شغل", "صحة", "تسوق", "تحويلات", "سحب كاش", "كريبتو", "رسوم وعمولات", "مرتب", "دخل", transfer, refund, "أخرى",
]
let sources = [
    "instapay": "InstaPay", "vodafone_cash": "VF-Cash", "orange_cash": "Orange Cash", "etisalat_cash": "e& Cash",
    "we_pay": "WE Pay", "fawry": "Fawry", "wallet_cards": "Wallet", "binance": "Binance",
    "trust_wallet": "Trust Wallet", "redotpay": "RedotPay", "kast": "Kast", "nbe": "NBE", "cib": "CIB", "qnb": "QNB",
    "banque_misr": "Banque Misr", "other_banks": "Bank",
]
extension String {
    var clean: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var digits: String {
        replacingOccurrences(of: "٫", with: ".").replacingOccurrences(of: "٬", with: ",")
            .map { $0.wholeNumberValue.map(String.init) ?? String($0) }.joined()
    }
    var key: String {
        digits.lowercased().folding(options: .diacriticInsensitive, locale: Locale(identifier: "ar"))
            .replacingOccurrences(of: "[أإآ]", with: "ا", options: .regularExpression)
            .replacingOccurrences(of: "ة", with: "ه").replacingOccurrences(of: "ى", with: "ي")
            .replacingOccurrences(of: #"[\sـ]+"#, with: " ", options: .regularExpression).clean
    }
    func matches(_ regex: String) -> Bool { range(of: regex, options: [.regularExpression, .caseInsensitive]) != nil }
    func groups(_ regex: String) -> [[String]] {
        guard let r = try? NSRegularExpression(pattern: regex, options: [.caseInsensitive]) else { return [] }
        return r.matches(in: self, range: NSRange(startIndex..., in: self)).map { match in
            (0..<match.numberOfRanges).map { Range(match.range(at: $0), in: self).map { String(self[$0]) } ?? "" }
        }
    }
}
func decimal(_ input: String) -> Decimal? {
    var s = input.digits.clean
    if s.matches(#"^-?\d{1,3}(,\d{3})+(\.\d+)?$"#) {
        s = s.replacingOccurrences(of: ",", with: "")
    } else if s.matches(#"^-?\d+,\d{1,2}$"#) {
        s = s.replacingOccurrences(of: ",", with: ".")
    }
    guard s.matches(#"^-?\d{1,16}(\.\d{1,12})?$"#) else { return nil }
    return Decimal(string: s, locale: Locale(identifier: "en_US_POSIX"))
}
extension Decimal {
    var raw: String { NSDecimalNumber(decimal: self).stringValue }
    var double: Double { NSDecimalNumber(decimal: self).doubleValue }
    func rounded(_ digits: Int = 2) -> Decimal {
        var value = self
        var result = Decimal.zero
        NSDecimalRound(&result, &value, digits, .plain)
        return result
    }
}
extension Date {
    var ms: Double { (timeIntervalSince1970 * 1000).rounded() }
    var month: Date { Calendar.current.dateInterval(of: .month, for: self)?.start ?? self }
    var day: Date { Calendar.current.startOfDay(for: self) }
    func offset(_ n: Int, _ unit: Calendar.Component = .month) -> Date {
        Calendar.current.date(byAdding: unit, value: n, to: self) ?? self
    }
}
func dateOf(_ ms: Double) -> Date { Date(timeIntervalSince1970: ms / 1000) }
extension Array where Element: Identifiable, Element.ID == Int {
    var nextID: Int { (map(\.id).max() ?? 0) + 1 }
}

struct Account: Codable, Identifiable {
    var id: Int
    var name: String
    var balance: Decimal
    var currency: String
    var includeInTotal: Bool?
    var isCredit: Bool?
    var balanceKnown: Bool?
    var type, agentId, accountKey: String?
    var balanceAt, updatedAt: Double?
    var counts: Bool { includeInTotal != false && isCredit != true && balanceKnown != false }
}
enum Direction: String, Codable, CaseIterable {
    case income = "IN"
    case expense = "OUT"
    var name: String { self == .income ? L("دخل", "Income") : L("مصروف", "Expense") }
}
struct Entry: Codable, Identifiable {
    var id: Int
    var accountId: Int?
    var amount: Decimal
    var currency: String
    var direction: Direction
    var timestamp: Double
    var merchant, note: String?
    var reimbursable: Bool?
    var reimbursedAt: Double?
    var excluded: Bool?
    var source, category, purpose, agentId, rawText, fingerprint, invoiceNo: String?
    var balanceAfter: Decimal?
    var quantity: Int?
    var amountEdited, affectsBalance: Bool?
    var linkedIDs: [Int]?
    var requestID: Int?
    var signed: Decimal { direction == .income ? amount : -amount }
    var date: Date { dateOf(timestamp) }
    var personal: Bool { excluded != true && reimbursable != true }
    var label: String {
        merchant?.clean.isEmpty == false ? merchant! : T(category ?? (direction == .income ? "دخل" : "أخرى"))
    }
    var group: String { purpose ?? "OTHER" }
    var company: Bool { reimbursable == true && direction == .expense }
    var searchText: String {
        [merchant, note, category, purpose, invoiceNo, rawText, agentId, amount.raw].compactMap { $0 }.joined(
            separator: " ")
    }
    var booked: Bool { affectsBalance ?? (source == "MANUAL" && excluded != true) }
}
struct Budget: Codable {
    var category: String
    var limit: Decimal
}
struct Insight: Codable, Identifiable {
    var id: Int
    var agentId, title, body: String
    var severity: Int = 0
    var timestamp: Double
    var dedupKey: String
    var read: Bool = false
    var archived: Bool = false
    var resolved: Bool?
    var isRequest: Bool { dedupKey.hasPrefix("instapay_request|") }
    var displayTitle: String {
        if isRequest || dedupKey.hasPrefix("import|") { return Capture(body).heading }
        return title
    }
    var waiting: Bool { !archived && resolved != true }
}
struct StockItem: Codable, Identifiable {
    var id: Int
    var name, key, category: String
    var isOut: Bool
    var outAt: Double?
    var aliases = ""
    var createdAt = Date.now.ms
    var quantity: Decimal?
    mutating func set(_ value: Decimal) {
        quantity = max(0, value)
        isOut = value <= 0
        outAt = isOut ? Date.now.ms : nil
    }
}
struct StockPrice: Codable, Identifiable {
    var id, itemId: Int
    var price, qty: Decimal
    var store: String?
    var at: Double
    var fromReceipt: Bool
}
struct Line: Codable {
    var ts: Double
    var title, category: String
    var qty: Int
    var unit, total: Decimal
    var currency: String
    var reimbursed: Bool
    var note: String?
}
struct Invoice: Codable, Identifiable {
    var id: Int
    var number: String
    var createdAt: Double
    var company, employee, scope: String
    var total: Decimal
    var itemCount: Int
    var itemsJson: String
    var lines: [Line] { (try? JSONDecoder().decode([Line].self, from: Data(itemsJson.utf8))) ?? [] }
    var code: String { lines.first?.currency ?? "EGP" }
}
struct UserRule: Codable {
    var k, c: String
    var p, n, d: String?
    var m: Bool?
    var x: [String]?
    func matches(_ text: String, _ direction: Direction) -> Bool {
        guard d?.isEmpty != false || d == direction.rawValue else { return false }
        return ([k] + (x ?? [])).contains { part in
            guard !part.clean.isEmpty else { return false }
            return text.key.matches(
                part.key.components(separatedBy: "#").map(NSRegularExpression.escapedPattern).joined(
                    separator: #"\d+(?:[.,]\d+)*"#))
        }
    }
}
struct Taxonomy: Codable {
    var custom: [String] = []
    var rules: [UserRule] = []
    var purposes: [String: String] = [:]
}
struct Salary: Codable {
    var payer = ""
    var amount: Decimal = 0
    var day = 0
    var exact = false
}
struct Preferences: Codable {
    var salary = Salary()
    var rates: [String: Decimal] = [:]  // EGP per unit
    var ratesAt: Double?
    var gold: Decimal?
    var goldAt: Double?
    var goldHistory: [String: Decimal] = [:]
    var premium: Decimal = 0
    var taxonomy = Taxonomy()
    var disabled: Set<String> = []
    var autoAccounts: [String: Int] = [:]
    var employee = "", company = ""
    var low: Decimal = 500, large: Decimal = 5000
    var filters: [String: TxnFilter] = [:]
    var autoRates = false
    var voiceAuto = false
    func rate(_ code: String) -> Decimal? {
        if code == "EGP" { return 1 }
        guard let rate = rates[code == "USDT" ? "USD" : code], rate > 0 else { return nil }
        return rate
    }
    func grams(_ k: Int) -> Decimal? {
        guard let ounce = gold, let usd = rate("USD") else { return nil }
        return ounce * usd * Decimal(k) / 24 / Decimal(string: "31.1034768")! * (1 + premium / 100)
    }
    mutating func readAndroid(_ input: [String: Any]) {
        func v(_ key: String) -> Any? { (input[key] as? [String: Any])?["v"] }
        func number(_ key: String) -> Decimal? { (v(key) as? NSNumber).flatMap { decimal($0.stringValue) } }
        salary = Salary(
            payer: v("salary_payer") as? String ?? "", amount: number("salary_amount") ?? 0,
            day: (v("salary_fixed_day") as? Int ?? 0) == 0
                ? (v("salary_learned_day") as? Int ?? 0) : (v("salary_fixed_day") as? Int ?? 0),
            exact: v("salary_exact") as? Bool ?? false)
        disabled = Set(v("disabled_agents") as? [String] ?? [])
        company = v("invoice_company") as? String ?? ""
        employee = v("invoice_employee") as? String ?? ""
        low = number("low_balance") ?? low
        large = number("large_spend") ?? large
        gold = number("gold_ounce_usd")
        goldAt = number("gold_updated_at")?.double
        premium = number("gold_premium_pct") ?? 0
        ratesAt = number("rates_updated_at")?.double
        if let usd = number("usd_rate"), usd > 0 {
            rates["USD"] = usd
            if let raw = v("fx_per_usd") as? String,
                let fx = try? JSONDecoder().decode([String: Decimal].self, from: Data(raw.utf8))
            {
                for (code, r) in fx where r > 0 && code != "EGP" { rates[code] = usd / r }
            }
        }
        if let raw = v("taxonomy") as? String,
            let value = try? JSONDecoder().decode(Taxonomy.self, from: Data(raw.utf8))
        {
            taxonomy = value
        }
    }
}

struct TxnFilter: Codable, Equatable {
    var month = Date.now.month
    var period = 0
    var start = Date.now.month, end = Date.now
    var account: Int?
    var direction: Direction?
    var query = "", purpose = "", category = "", source = "", min = "", max = "", currency = ""
    var excluded = false, company = false
    func accepts(_ e: Entry) -> Bool {
        if period == 0 && month.month != e.date.month { return false }
        if period == 2 && !(start.day <= e.date && e.date < end.day.offset(1, .day)) { return false }
        return (account == nil || account == e.accountId) && (direction == nil || direction == e.direction)
            && (query.isEmpty || (e.searchText + " " + T(e.category ?? "")).localizedStandardContains(query))
            && (purpose.isEmpty || purpose == e.group) && (category.isEmpty || category == e.category)
            && (source.isEmpty || source == e.source) && (currency.isEmpty || currency == e.currency)
            && (excluded || e.excluded != true) && (company || !e.company)
            && (decimal(min).map { e.amount >= $0 } ?? true) && (decimal(max).map { e.amount <= $0 } ?? true)
    }
}

struct Ledger: Codable {
    var magic = "geebak-ios-backup"
    var format = 1
    var accounts: [Account] = []
    var transactions: [Entry] = []
    var budgets: [Budget] = []
    var insights: [Insight] = []
    var stockItems: [StockItem] = []
    var stockPrices: [StockPrice] = []
    var invoices: [Invoice] = []
    var prefs = Preferences()
    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        guard ["nabd-backup", "geebak-ios-backup"].contains(try c.decode(String.self, forKey: .magic)),
            try c.decode(Int.self, forKey: .format) == 1
        else { throw CocoaError(.fileReadCorruptFile) }
        accounts = try c.decode([Account].self, forKey: .accounts)
        transactions = try c.decode([Entry].self, forKey: .transactions)
        budgets = try c.decodeIfPresent([Budget].self, forKey: .budgets) ?? []
        insights = try c.decodeIfPresent([Insight].self, forKey: .insights) ?? []
        stockItems = try c.decodeIfPresent([StockItem].self, forKey: .stockItems) ?? []
        stockPrices = try c.decodeIfPresent([StockPrice].self, forKey: .stockPrices) ?? []
        invoices = try c.decodeIfPresent([Invoice].self, forKey: .invoices) ?? []
        prefs = try c.decodeIfPresent(Preferences.self, forKey: .prefs) ?? Preferences()
    }
    static func decode(_ data: Data) throws -> Ledger {
        var v = try JSONDecoder().decode(Ledger.self, from: data)
        if let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            obj["magic"] as? String == "nabd-backup",
            let settings = obj["settings"] as? [String: Any]
        {
            v.prefs.readAndroid(settings)
        }
        for ids in [
            v.accounts.map(\.id), v.transactions.map(\.id), v.stockItems.map(\.id), v.stockPrices.map(\.id),
            v.invoices.map(\.id), v.insights.map(\.id),
        ] {
            guard Set(ids).count == ids.count, ids.allSatisfy({ $0 >= 0 && $0 < Int.max - 100000 }) else {
                throw CocoaError(.fileReadCorruptFile)
            }
        }
        guard v.transactions.allSatisfy({ $0.amount > 0 && $0.timestamp.isFinite && ($0.quantity ?? 1) > 0 }),
            v.stockPrices.allSatisfy({ $0.price >= 0 }), (0...31).contains(v.prefs.salary.day)
        else { throw CocoaError(.fileReadCorruptFile) }
        return v
    }
    var allCategories: [String] {
        Array(Set(categories + prefs.taxonomy.custom + transactions.compactMap(\.category))).sorted { T($0) < T($1) }
    }
    func account(_ id: Int?) -> Account? { accounts.first { $0.id == id } }
    func draft(_ dir: Direction = .expense, company: Bool = false) -> Entry {
        let account = accounts.first
        return Entry(
            id: transactions.nextID, accountId: account?.id, amount: 0, currency: account?.currency ?? "EGP",
            direction: dir, timestamp: Date.now.ms, reimbursable: company, source: "MANUAL",
            category: dir == .income ? "دخل" : "أخرى", purpose: company ? "WORK" : "OTHER", affectsBalance: true)
    }
    mutating func adjust(_ e: Entry, _ sign: Decimal) {
        guard e.booked, let i = accounts.firstIndex(where: { $0.id == e.accountId && $0.currency == e.currency }) else {
            return
        }
        if let snapshot = accounts[i].balanceAt, e.timestamp <= snapshot { return }
        accounts[i].balance += sign * e.signed
    }
    mutating func save(_ entry: Entry) {
        if let i = transactions.firstIndex(where: { $0.id == entry.id }) {
            let old = transactions[i]
            if old.amount != entry.amount || old.direction != entry.direction || old.currency != entry.currency {
                if let j = insights.firstIndex(where: { $0.id == old.requestID }) { insights[j].resolved = false }
            }
            adjust(old, -1)
            transactions[i] = entry
            if old.amount != entry.amount || old.direction != entry.direction || old.currency != entry.currency {
                transactions[i].requestID = nil
            }
        } else {
            transactions.append(entry)
        }
        adjust(entry, 1)
    }
    mutating func remove(_ id: Int) {
        guard let i = transactions.firstIndex(where: { $0.id == id }) else { return }
        let e = transactions.remove(at: i)
        adjust(e, -1)
        if let linked = e.linkedIDs {
            for j in transactions.indices where linked.contains(transactions[j].id) {
                transactions[j].reimbursedAt = nil
            }
        }
        if let k = insights.firstIndex(where: { $0.id == e.requestID }) { insights[k].resolved = false }
        if let key = e.fingerprint, let j = insights.firstIndex(where: { $0.dedupKey == key }) {
            insights[j].resolved = false
        }
    }
    func converted(_ amount: Decimal, _ from: String, _ to: String = "EGP") -> Decimal? {
        if from == to { return amount }
        guard let a = prefs.rate(from), let b = prefs.rate(to) else { return nil }
        return amount * a / b
    }
    func salaryDate(_ now: Date = .now) -> (Date, Bool)? {
        let day = prefs.salary.day
        guard day > 0, !prefs.disabled.contains("salary") else { return nil }
        func due(_ month: Date) -> Date { min(month.offset(day - 1, .day), month.offset(1).offset(-1, .day)) }
        let expected = due(now.month)
        let paid = transactions.contains {
            $0.direction == .income && $0.personal && $0.category == "مرتب" && $0.date >= expected.offset(-10, .day)
        }
        return (paid ? due(now.month.offset(1)) : expected, paid)
    }
    func budgetSpent(_ purpose: String, month: Date) -> Decimal {
        transactions.filter {
            $0.group == purpose && $0.date.month == month.month && $0.personal && $0.direction == .expense
        }
        .reduce(0) { $0 + (converted($1.amount, $1.currency) ?? 0) }
    }
}

extension Ledger {
    func stockMatch(_ name: String) -> StockItem? {
        let key = name.key
        return stockItems.first {
            $0.key.key == key || $0.name.key == key || $0.aliases.key.components(separatedBy: "\n").contains(key)
        }
    }
    func history(_ item: Int) -> [StockPrice] {
        stockPrices.filter { $0.itemId == item }.sorted { ($0.at, $0.id) > ($1.at, $1.id) }
    }
    mutating func stockSave(_ item: StockItem, price: Decimal?, qty: Decimal, shop: String, date: Date, receipt: Bool) {
        if let i = stockItems.firstIndex(where: { $0.id == item.id }) {
            stockItems[i] = item
        } else {
            stockItems.append(item)
        }
        if let price, price > 0 {
            stockPrices.append(
                StockPrice(
                    id: stockPrices.nextID, itemId: item.id, price: price, qty: qty, store: shop, at: date.ms,
                    fromReceipt: receipt))
        }
    }
}

extension Ledger {
    func custody(_ code: String) -> Decimal {
        transactions.filter { $0.currency == code }.reduce(Decimal.zero) { sum, e in
            switch e.category {
            case advance: return sum + e.amount
            case returned, used: return sum - e.amount
            default: return sum
            }
        }
    }
    func settleIDs(_ items: [Entry], limit: Decimal) -> Set<Int> {
        let sorted = items.sorted { $0.timestamp < $1.timestamp }
        var reached: [Decimal: [Int]] = [0: []]
        var left = limit
        var fallback = Set<Int>()
        for e in sorted {
            if e.amount <= left {
                fallback.insert(e.id)
                left -= e.amount
            }
            if reached.count >= 40000 { continue }
            for (sum, ids) in reached {
                let next = sum + e.amount
                if next == limit { return Set(ids + [e.id]) }
                if next < limit && reached[next] == nil { reached[next] = ids + [e.id] }
            }
        }
        return fallback
    }
    mutating func createInvoice(_ items: [Entry], company: String, employee: String) throws -> Invoice {
        let now = Date.now
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd"
        let prefix = "GBK-" + formatter.string(from: now) + "-"
        var sequence = 1
        while invoices.contains(where: { $0.number == prefix + String(format: "%03d", sequence) }) { sequence += 1 }
        let number = prefix + String(format: "%03d", sequence)
        let lines = items.map { e in
            Line(
                ts: e.timestamp, title: e.label, category: e.category ?? "أخرى", qty: e.quantity ?? 1,
                unit: e.amount / Decimal(e.quantity ?? 1), total: e.amount, currency: e.currency,
                reimbursed: e.reimbursedAt != nil, note: e.note)
        }
        let data = try JSONEncoder().encode(lines)
        let invoice = Invoice(
            id: invoices.nextID, number: number, createdAt: now.ms, company: company, employee: employee,
            scope: L("مصاريف الشركة", "Company expenses"), total: items.reduce(0) { $0 + $1.amount },
            itemCount: items.count, itemsJson: String(decoding: data, as: UTF8.self))
        prefs.company = company
        prefs.employee = employee
        invoices.append(invoice)
        let ids = Set(items.map(\.id))
        for j in transactions.indices where ids.contains(transactions[j].id) {
            transactions[j].invoiceNo = [transactions[j].invoiceNo, number].compactMap { $0 }.joined(separator: ",")
        }
        return invoice
    }
}
