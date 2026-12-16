import Foundation

var arabic: Bool {
    switch UserDefaults.standard.string(forKey: "language") {
    case "ar": return true
    case "en": return false
    default: return Bundle.main.preferredLocalizations.first == "ar"
    }
}
var appLocale: Locale { Locale(identifier: arabic ? "ar_EG" : "en_GB") }
func L(_ ar: String, _ en: String) -> String { arabic ? ar : en }
func T(_ key: String) -> String {
    arabic ? key : (android.translations[key] ?? key)
}
struct AndroidData: Decodable {
    struct Rule: Decodable {
        var category, purpose: String
        var words: [String]
    }
    struct Word: Decodable {
        let kind: String
        let value: Decimal
    }
    struct Hint: Decodable {
        let category: String
        let words: [String]
    }
    var spoken: [String: Word]?
    var hints: [Hint]?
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
func purposeName(_ key: String, inArabic: Bool = arabic) -> String {
    let labels =
        inArabic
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
func sourceName(_ id: String) -> String? {
    if arabic {
        switch id {
        case "nbe": return "البنك الأهلي المصري"
        case "banque_misr": return "بنك مصر"
        case "other_banks": return "بنوك أخرى"
        case "wallet_cards": return "المحفظة"
        case "vodafone_cash": return "فودافون كاش"
        case "orange_cash": return "أورنج كاش"
        case "etisalat_cash": return "اتصالات كاش"
        case "fawry": return "فوري"
        default: break
        }
    }
    return id == "other_banks" ? "Other banks" : sources[id]
}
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
    func geebakDate(date: Date.FormatStyle.DateStyle, time: Date.FormatStyle.TimeStyle) -> String {
        formatted(
            Date.FormatStyle(date: date, time: time, locale: appLocale, calendar: Calendar(identifier: .gregorian)))
    }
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
    var hidden: Bool?
    var counts: Bool { hidden != true && includeInTotal != false && isCredit != true && balanceKnown != false }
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
        let fields = [
            merchant, note, category, purpose, invoiceNo, rawText, agentId, amount.raw,
            android.translations[category ?? ""], purposeName(group, inArabic: true),
            purposeName(group, inArabic: false),
        ]
        return fields.compactMap { $0 }.joined(separator: " ")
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
        let parts = dedupKey.components(separatedBy: "|")
        switch parts.first {
        case "low": return L("رصيد منخفض", "Low balance")
        case "repeat": return L("دفعة شهرية متكررة", "Recurring monthly payment")
        case "large": return L("مصروف كبير", "Large expense")
        case "salary":
            return ["Salary overdue", "المرتب متأخر"].contains(title)
                ? L("المرتب متأخر", "Salary overdue") : L("ميعاد المرتب", "Payday")
        case "budget" where parts.count == 4 && purposes.contains(parts[2]):
            return purposeName(parts[2]) + " · " + parts[3] + "%"
        default: return title
        }
    }
    var displayBody: String {
        if dedupKey.hasPrefix("budget|"), let separator = body.range(of: " · ") {
            return L("استهلاك الميزانية", "Budget used") + body[separator.lowerBound...]
        }
        return body
    }
    var waiting: Bool { !archived && resolved != true }
}
// Keep catalogue identities stable across the two languages and Android backups.
enum StockNames {
    static let names = Set(android.catalog.values.flatMap { $0 })
    static let originals: [String: String] = Dictionary(
        names.sorted().compactMap { name in android.translations[name].map { ($0.key, name) } },
        uniquingKeysWith: { first, _ in first })
    static let searchTerms = Dictionary(
        uniqueKeysWithValues: names.map { name in
            (name, (name + " " + (android.translations[name] ?? "")).key)
        })
    static func canonical(_ name: String) -> String {
        if names.contains(name) { return name }
        return originals[name.key] ?? name
    }
    static func display(_ name: String) -> String {
        let original = canonical(name)
        return names.contains(original) ? T(original) : name
    }
    static func matches(_ name: String, _ query: String, aliases: String = "") -> Bool {
        if query.isEmpty { return true }
        let original = canonical(name)
        let text = searchTerms[original] ?? original.key
        let needle = query.key
        return text.contains(needle) || (!aliases.isEmpty && aliases.key.contains(needle))
    }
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
enum InvoiceScope: String, CaseIterable {
    case selected = "المحدد"
    case outstanding = "المستحقة"
    case all = "الكل"
    var name: String {
        switch self {
        case .selected: return L(rawValue, "Selected")
        case .outstanding: return L(rawValue, "Outstanding")
        case .all: return L(rawValue, "All")
        }
    }
    func entries(_ items: [Entry], selection: Set<Int>) -> [Entry] {
        items.filter { e in
            guard e.company else { return false }
            switch self {
            case .selected: return selection.contains(e.id)
            case .outstanding: return e.reimbursedAt == nil
            case .all: return true
            }
        }
    }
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
        if let raw = v("saved_filters") as? String,
            let rows = try? JSONSerialization.jsonObject(with: Data(raw.utf8)) as? [[String: Any]]
        {
            for row in rows {
                guard let name = row["name"] as? String, !name.clean.isEmpty,
                    let filter = TxnFilter.androidFilter(row)
                else { continue }
                filters[name] = filter
            }
        }
        if let raw = v("gold_history") as? String,
            let history = try? JSONDecoder().decode([String: Decimal].self, from: Data(raw.utf8))
        {
            for (key, price) in history where price > 0 {
                if let day = Int(key), let date = Date.androidDay(day) {
                    goldHistory[String(date.ms)] = price
                }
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
    var companyOnly: Bool?
    var amountInEGP: Bool?
    var onlyExcluded: Bool?
    var realIncome: Bool?
    var multiAccounts: Set<Int>?
    var multiCategories: Set<String>?
    var multiPurposes: Set<String>?
    var multiSources: Set<String>?
    func accepts(_ e: Entry, prefs: Preferences? = nil) -> Bool {
        (bounds()?.contains(e.date) ?? true) && matchesFields(e, prefs: prefs)
    }
    func matchesFields(_ e: Entry, prefs: Preferences? = nil) -> Bool {
        if companyOnly == true && !e.company { return false }
        let amount = amountInEGP == true ? e.amount * (prefs?.rate(e.currency) ?? 1) : e.amount
        if onlyExcluded == true && e.excluded != true { return false }
        if realIncome == true && (e.direction != .income || e.topUp) { return false }
        if multiAccounts?.isEmpty == false && multiAccounts?.contains(e.accountId ?? -1) != true { return false }
        if multiCategories?.isEmpty == false && multiCategories?.contains(e.category ?? "أخرى") != true { return false }
        if multiPurposes?.isEmpty == false && multiPurposes?.contains(e.group) != true { return false }
        if multiSources?.isEmpty == false && multiSources?.contains(e.source ?? "MANUAL") != true { return false }
        if (!purpose.isEmpty || multiPurposes?.isEmpty == false) && e.direction == .income && !e.topUp { return false }
        if !query.isEmpty {
            let text = e.searchText.key
            if !query.key.split(separator: " ").allSatisfy({ text.contains($0) }) { return false }
        }
        return (account == nil || account == e.accountId) && (direction == nil || direction == e.direction)
            && (purpose.isEmpty || purpose == e.group) && (category.isEmpty || category == e.category)
            && (source.isEmpty || source == e.source) && (currency.isEmpty || currency == e.currency)
            && (excluded || onlyExcluded == true || e.excluded != true)
            && (company || companyOnly == true || !e.company)
            && (decimal(min).map { amount >= $0 } ?? true) && (decimal(max).map { amount <= $0 } ?? true)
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
            let hidden = ((settings["hidden_accounts"] as? [String: Any])?["v"] as? [String] ?? []).compactMap(Int.init)
            for id in hidden { v.setHidden(id, true) }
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
        let account = visibleAccounts.first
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
        // Detach this expense without reversing a separate payment or changing an issued invoice.
        for j in transactions.indices where transactions[j].linkedIDs?.contains(id) == true {
            transactions[j].linkedIDs?.removeAll { $0 == id }
            if transactions[j].linkedIDs?.isEmpty == true { transactions[j].linkedIDs = nil }
        }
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
    func displayEquivalent(_ amount: Decimal, _ source: String, _ target: String) -> Decimal? {
        guard target != source, target == "EGP" || target == "USD" else { return nil }
        return converted(amount, source, target)
    }
    func salaryDate(_ now: Date = .now) -> (Date, Bool)? {
        let day = prefs.salary.day > 0 ? prefs.salary.day : learnedDay
        guard day > 0, !prefs.disabled.contains("salary") else { return nil }
        func due(_ month: Date) -> Date { min(month.offset(day - 1, .day), month.offset(1).offset(-1, .day)) }
        let expected = due(now.month)
        let paid = visibleEntries.contains {
            $0.direction == .income && $0.personal && $0.category == "مرتب" && $0.date >= expected.offset(-10, .day)
        }
        return (paid ? due(now.month.offset(1)) : expected, paid)
    }
    func budgetSpent(_ purpose: String, month: Date) -> Decimal {
        visibleEntries.filter {
            $0.group == purpose && $0.date.month == month.month && $0.personal && $0.direction == .expense
        }
        .reduce(0) { $0 + (converted($1.amount, $1.currency) ?? 0) }
    }
}

extension Ledger {
    mutating func addCatalogItem(_ name: String, category: String, shopping: Bool) {
        let canonical = StockNames.canonical(name)
        guard !canonical.clean.isEmpty, stockMatch(canonical) == nil else { return }
        stockItems.append(
            StockItem(
                id: stockItems.nextID, name: canonical, key: canonical.key,
                category: category, isOut: shopping, quantity: shopping ? 0 : 1))
    }
    // Index the ledger once per catalogue render, including aliases from older backups.
    var stockedKeys: Set<String> {
        Set(
            stockItems.flatMap { item in
                [item.key.key, StockNames.canonical(item.name).key]
                    + item.aliases.split(separator: "\n").map { StockNames.canonical(String($0)).key }
            })
    }
    func stockMatch(_ name: String) -> StockItem? {
        let key = StockNames.canonical(name).key
        return stockItems.first {
            $0.key.key == key || StockNames.canonical($0.name).key == key
                || $0.aliases.components(separatedBy: "\n").contains { StockNames.canonical($0).key == key }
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
        visibleEntries.filter { $0.currency == code }.reduce(Decimal.zero) { sum, e in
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
    mutating func createInvoice(_ items: [Entry], company: String, employee: String, scope: InvoiceScope = .selected)
        throws -> Invoice
    {
        guard let first = items.first, items.allSatisfy({ $0.company && $0.currency == first.currency })
        else { throw CocoaError(.fileWriteUnknown) }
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
            scope: scope.rawValue, total: items.reduce(0) { $0 + $1.amount },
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

extension Ledger {
    var visibleAccounts: [Account] { accounts.filter { $0.hidden != true } }
    var visibleEntries: [Entry] {
        let hidden = Set(accounts.filter { $0.hidden == true }.map(\.id))
        if hidden.isEmpty { return transactions }
        return transactions.filter { e in !hidden.contains(e.accountId ?? -1) }
    }
    var learnedDay: Int {
        let days = visibleEntries.filter { $0.personal && $0.direction == .income && $0.category == "مرتب" }
            .sorted { $0.timestamp > $1.timestamp }.prefix(12).map { Calendar.current.component(.day, from: $0.date) }
            .sorted()
        return days.isEmpty ? 0 : days[days.count / 2]
    }
    func settlements(for entry: Entry) -> [Entry] {
        guard entry.personal, entry.direction == .income, !entry.topUp, entry.category != "مرتب" else { return [] }
        let pending = visibleEntries.filter {
            $0.company && $0.reimbursedAt == nil && $0.currency == entry.currency && $0.timestamp <= entry.timestamp
        }
        let picked = settleIDs(pending, limit: entry.amount)
        let subset = pending.filter { picked.contains($0.id) }
        return subset.reduce(Decimal.zero, { $0 + $1.amount }) == entry.amount ? subset : []
    }
    mutating func reconcile(_ incomeID: Int) {
        guard let pos = transactions.firstIndex(where: { $0.id == incomeID }) else { return }
        let income = transactions[pos]
        let ids = Set(settlements(for: income).map(\.id))
        guard !ids.isEmpty else { return }
        transactions[pos].affectsBalance = income.booked
        transactions[pos].category = refund
        transactions[pos].excluded = true
        transactions[pos].linkedIDs = Array(ids)
        for i in transactions.indices where ids.contains(transactions[i].id) {
            transactions[i].reimbursedAt = income.timestamp
        }
    }
    mutating func setHidden(_ id: Int, _ hidden: Bool) {
        guard let i = accounts.firstIndex(where: { $0.id == id }) else { return }
        accounts[i].hidden = hidden
    }
    func recategorized(_ rule: UserRule) -> [Entry] {
        visibleEntries.compactMap { entry in
            guard entry.personal, entry.linkedIDs == nil,
                rule.matches(rule.m == false ? entry.merchant ?? "" : entry.searchText, entry.direction)
            else { return nil }
            var e = entry
            e.category = rule.c
            if let p = rule.p, !p.isEmpty { e.purpose = p }
            if let name = rule.n, !name.isEmpty { e.merchant = name }
            return e
        }
    }
}
extension Entry {
    var topUp: Bool {
        direction == .income && source == "MANUAL" && group != "OTHER" && category != "مرتب" && category != refund
    }
}
extension TxnFilter {
    static var periodTitles: [String] {
        arabic
            ? [
                "شهر محدد", "كل الفترات", "فترة محددة", "النهاردة", "امبارح", "الأسبوع ده", "آخر ٧ أيام",
                "الشهر اللي فات", "آخر ٣٠ يوم", "آخر ٣ شهور", "آخر ٦ شهور", "السنة دي", "الشهر ده",
            ]
            : [
                "Selected month", "All time", "Date range", "Today", "Yesterday", "This week", "Last 7 days",
                "Last month", "Last 30 days", "Last 3 months", "Last 6 months", "This year", "This month",
            ]
    }
    func bounds(_ today: Date = .now) -> Range<Date>? {
        let day = today.day
        let tomorrow = day.offset(1, .day)
        switch period {
        case 1: return nil
        case 2: return Swift.min(start.day, end.day)..<Swift.max(start.day, end.day).offset(1, .day)
        case 3: return day..<tomorrow
        case 4: return day.offset(-1, .day)..<day
        case 5: return day.offset(-(Calendar.current.component(.weekday, from: day) % 7), .day)..<tomorrow
        case 6: return day.offset(-6, .day)..<tomorrow
        case 7: return day.month.offset(-1)..<day.month
        case 8: return day.offset(-29, .day)..<tomorrow
        case 9, 10: return day.offset(period == 9 ? -3 : -6).offset(1, .day)..<tomorrow
        case 11: return (Calendar.current.dateInterval(of: .year, for: today)?.start ?? day)..<tomorrow
        case 12: return day.month..<tomorrow
        default: return month.month..<month.month.offset(1)
        }
    }
    func shifted(_ by: Int, comparison: Bool = false) -> TxnFilter {
        guard let range = bounds() else { return self }
        var f = self
        if [0, 7, 12].contains(period) {
            f.period = 0
            f.month = range.lowerBound.offset(by)
            if comparison && range.lowerBound == Date.now.month {
                f.period = 2
                f.start = f.month
                f.end = Swift.min(f.start.offset(1).offset(-1, .day), Date.now.day.offset(by))
            }
        } else {
            let duration =
                Calendar.current.dateComponents([.day], from: range.lowerBound, to: range.upperBound).day ?? 1
            f.period = 2
            f.start = range.lowerBound.offset(by * duration, .day)
            f.end = range.upperBound.offset(by * duration - 1, .day)
        }
        return f
    }
    func apply(_ list: [Entry], prefs: Preferences? = nil) -> [Entry] {
        let range = bounds()
        return list.filter { (range?.contains($0.date) ?? true) && matchesFields($0, prefs: prefs) }
    }
}

extension TxnFilter {
    mutating func expandSelections() {
        if let account {
            multiAccounts = [account]
            self.account = nil
        }
        if !purpose.isEmpty {
            multiPurposes = [purpose]
            purpose = ""
        }
        if !category.isEmpty {
            multiCategories = [category]
            category = ""
        }
        if !source.isEmpty {
            multiSources = [source]
            source = ""
        }
    }
}

func spokenDigits(_ text: String) -> String {
    typealias Word = AndroidData.Word
    func word(_ token: String) -> Word? {
        if let n = decimal(token) { return Word(kind: "DIGIT", value: n) }
        return android.spoken?[token]
    }
    func lookup(_ raw: String) -> (Word, Bool)? {
        let key = raw.key
        if let a = word(key) { return (a, false) }
        if key.hasPrefix("و") || key.hasPrefix("ب"), let b = word(String(key.dropFirst())) {
            return (b, key.hasPrefix("و"))
        }
        return nil
    }
    let tokens = text.digits.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    var result: [String] = []
    var i = 0
    while i < tokens.count {
        guard let (first, prefix) = lookup(tokens[i]), first.value >= 1 else {
            result.append(tokens[i])
            i += 1
            continue
        }
        var group = [first]
        i += 1
        while i < tokens.count, let last = group.last {
            let join = tokens[i] == "و"
            let k = join ? i + 1 : i
            guard k < tokens.count, let (next, connected) = lookup(tokens[k]) else { break }
            let isUnits = last.value < 10 && next.kind == "SMALL" && next.value >= 20
            let joinable =
                next.kind == "SCALE"
                || ((connected || join) && (next.value < last.value || isUnits)
                    && !(last.kind == "DIGIT" && next.kind == "DIGIT"))
            if !joinable { break }
            group.append(next)
            i = k + 1
        }
        var total = Decimal.zero
        var current = Decimal.zero
        var lastScale: Decimal = 1
        for n in group {
            switch n.kind {
            case "SCALE":
                total += max(1, current) * n.value
                current = 0
                lastScale = n.value
            case "ADD_SCALE":
                total += current + n.value
                current = 0
                lastScale = n.value / 2
            case "HALF", "QUARTER": total += lastScale * n.value
            default:
                current += n.value
                lastScale = n.kind == "HUNDRED" ? 100 : 1
            }
        }
        result.append((prefix ? "و" : "") + (total + current).raw)
    }
    return result.joined(separator: " ")
}

extension Date {
    // LocalDate.toEpochDay is a calendar day, not a timestamp in UTC.
    static func androidDay(_ days: Int) -> Date? {
        let calendar = Calendar(identifier: .gregorian)
        guard (-719162...2_932_896).contains(days),
            let origin = calendar.date(from: DateComponents(year: 1970, month: 1, day: 1))
        else { return nil }
        return calendar.date(byAdding: .day, value: days, to: origin).map { calendar.startOfDay(for: $0) }
    }
}

extension TxnFilter {
    static func androidFilter(_ row: [String: Any]) -> Self? {
        let periods = [
            "MONTH", "ALL", "CUSTOM", "TODAY", "YESTERDAY", "THIS_WEEK", "LAST_7",
            "LAST_MONTH", "LAST_30", "LAST_3_MONTHS", "LAST_6_MONTHS", "THIS_YEAR", "THIS_MONTH",
        ]
        guard let period = periods.firstIndex(of: row["period"] as? String ?? "THIS_MONTH") else { return nil }
        var f = Self(period: period)
        if let month = row["month"] as? String, period == 0 {
            let parts = month.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 2, (1...9999).contains(parts[0]), (1...12).contains(parts[1]),
                let date = Calendar(identifier: .gregorian).date(
                    from: DateComponents(year: parts[0], month: parts[1], day: 1))
            else { return nil }
            f.month = date
        }
        if let days = row["from"] as? Int, let date = Date.androidDay(days) { f.start = date }
        if let days = row["to"] as? Int, let date = Date.androidDay(days) { f.end = date }
        f.direction = (row["dir"] as? String).flatMap(Direction.init(rawValue:))
        f.multiAccounts = (row["accounts"] as? [Int]).map(Set.init)
        f.multiCategories = (row["categories"] as? [String]).map(Set.init)
        f.multiPurposes = (row["purposes"] as? [String]).map(Set.init)
        f.multiSources = (row["sources"] as? [String]).map(Set.init)
        f.query = row["query"] as? String ?? ""
        f.min = (row["min"] as? NSNumber)?.stringValue ?? ""
        f.max = (row["max"] as? NSNumber)?.stringValue ?? ""
        f.amountInEGP = true
        f.companyOnly = row["company"] as? Bool
        f.company = row["showCompany"] as? Bool ?? false
        f.excluded = row["excluded"] as? Bool ?? false
        return f
    }
    func counted(_ entry: Entry) -> Bool { companyOnly == true ? entry.company : entry.personal }
}

struct Institution: Identifiable {
    let id: String
    let name: String
    let accounts: [Account]
    let total: Decimal
    let counted: Int
}

extension Account {
    var institutionID: String {
        guard let id = agentId, !id.isEmpty, id != "manual" else { return "manual:\(self.id)" }
        guard id == "other_banks" else { return id }
        let raw = accountKey?.components(separatedBy: "-").first ?? ""
        var bank = raw.uppercased().filter { $0.isLetter || $0.isNumber }
        while let suffix = ["EGYPT", "EGY", "EG", "BANK", "SMS", "ALERT", "ALERTS"].first(where: { bank.hasSuffix($0) }
        ),
            bank.count >= suffix.count + 2
        { bank.removeLast(suffix.count) }
        return bank.isEmpty ? "manual:\(self.id)" : "bank:" + bank
    }
    func exclusion(_ prefs: Preferences) -> String? {
        if hidden == true { return L("حساب مخفي", "Hidden account") }
        if isCredit == true { return L("حد ائتماني متاح", "Available credit") }
        if includeInTotal == false {
            if ["instapay", "wallet_cards"].contains(agentId) {
                return L("حساب وسيط، الرصيد محسوب في البنك", "Linked balance counted at the bank")
            }
            return L("مستبعد من الإجمالي", "Excluded from total")
        }
        if balanceKnown == false { return L("الرصيد محتاج تأكيد", "Balance needs confirmation") }
        if prefs.rate(currency) == nil { return L("سعر الصرف مش متاح", "Missing exchange rate") }
        return nil
    }
}
extension Ledger {
    var institutions: [Institution] {
        let groups = Dictionary(grouping: visibleAccounts, by: \.institutionID)
        return groups.compactMap { id, accounts -> Institution? in
            let sorted = accounts.sorted { a, b in
                if (a.isCredit == true) != (b.isCredit == true) { return b.isCredit == true }
                return a.name < b.name
            }
            guard let first = sorted.first else { return nil }
            let name = id.hasPrefix("bank:") ? String(id.dropFirst(5)) : sourceName(id) ?? first.name
            let values = sorted.filter(\.counts).compactMap { converted($0.balance, $0.currency) }
            return Institution(id: id, name: name, accounts: sorted, total: values.reduce(0, +), counted: values.count)
        }.sorted { $0.total == $1.total ? $0.name < $1.name : $0.total > $1.total }
    }
}
