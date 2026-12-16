import Foundation

struct Capture {
    let text: String
    var agent = "other_banks"
    var direction: Direction?
    var amount, balance: Decimal?
    var currency = "EGP"
    var request = false, sent = false, blocked = false, uncertain = false
    var party: String?
    static func sensitive(_ s: String) -> Bool {
        s.matches(
            #"\b(?:otp|pin|cvv|passcode|password)\b|one[- ]time|verification code|security code|(?:رمز|كود|رقم) (?:التحقق|التأكيد|التاكيد|السري|الأمان|التفعيل|سري)|كلمة (?:المرور|السر)"#
        )
    }
    init(_ input: String) {
        text = input
        let s = input.key
        blocked =
            Self.sensitive(input)
            || s.matches(
                #"\b(failed|declined|unsuccessful|rejected|cancelled|pending|expired|reversed|not paid)\b|لم يتم|مرفوض|قيد التنفيذ|فشل|تم الغاء|انتهت صلاحي"#
            )
        if s.matches(
            #"\b(?:cashback offer|discount|win a|special offer|promo code|subscribe now)\b|عرض لفتره|كود الخصم|اشترك الان|فرصه تكسب"#
        ) {
            blocked = true
        }
        if blocked { return }
        let prefix = input.components(separatedBy: "\n").first?.key ?? s
        let hits = android.agents.compactMap { id, words -> (String, Int)? in
            let positions = words.compactMap { word -> Int? in
                let pattern = #"(?<![a-z])"# + NSRegularExpression.escapedPattern(for: word.key) + #"(?![a-z])"#
                guard let r = prefix.range(of: pattern, options: .regularExpression) else { return nil }
                return prefix.distance(from: prefix.startIndex, to: r.lowerBound)
            }
            return positions.min().map { (id, $0) }
        }
        agent = hits.min(by: { $0.1 < $1.1 })?.0 ?? "other_banks"
        party = s.groups(#"([\w.+-]+@instapay)"#).first?[1]
        let isRequest = s.matches(
            #"\b(?:collect(?:ion)?|request(?:ed)? (?:money|payment|to pay)|(?:payment|money|pay) request|requested .{1,30} from you)\b|طلب (?:ال)?(?:تحصيل|دفع|فلوس|اموال)|مطالبه (?:بالدفع|ماليه)"#
        )
        sent = s.matches(
            #"\b(?:your (?:collect|payment|money) request|you (?:have )?(?:sent|requested)|request (?:has been )?sent|requested from)\b|ارسلت|بعت|طلبت|تم ارسال"#
        )
        let paidOut = s.matches(
            #"you (?:have )?(?:successfully )?paid (?:an? |the )?(?:(?:collect|money|payment) )?request|(?:قمت ب?دفع|دفعت|سددت|تم سدادك) طلب"#
        )
        let paidIn = s.matches(
            #"paid your (?:collect|money|payment) request|your (?:collect|money|payment) request (?:has been |was |is now )?paid|payment (?:was )?received|you (?:have )?received (?:egp ?)?\d|تم (?:استلام|تحصيل) (?:المبلغ|الفلوس|\d)|وصلت الفلوس"#
        )
        request = isRequest && !paidIn && !paidOut
        if request || paidOut || (isRequest && paidIn) { agent = "instapay" }
        if !request {
            let incoming =
                paidIn
                || s.matches(
                    #"\b(?:credited|received|deposited|deposit|refund|salary|income|earned)\b|تمت? (?:اضافه|ايداع|استلام|تحويل .{1,24} الي حسابك)|استلمت|وصلك|اتحولك|قبضت|دخل لي|اضيف|ايداع|وارد"#
                )
            let outgoing =
                paidOut
                || s.matches(
                    #"\b(?:paid|debited|spent|purchase|withdrawn|withdrawal|sent|transferred|deducted)\b|تم (?:خصم|سحب|دفع|شراء|ارسال|تحويل)|دفعت|اشتريت|صرفت|حولت|سحبت|خصم مبلغ|صادر"#
                )
            if paidIn != paidOut {
                direction = paidIn ? .income : .expense
            } else if incoming != outgoing {
                direction = incoming ? .income : .expense
            }
        }
        let unit = #"(?:egp|usd[t]?|eur|gbp|sar|aed|l\.?e\.?|جنيه(?:ا|ات)?|ج\.? ?م\.?|دولار|ريال|درهم|€|\$)"#
        let number = #"([0-9]+(?:[.,][0-9]+)*)"#
        let pattern = "(?:(" + unit + ")\\s*" + number + "|" + number + "\\s*(" + unit + "))"
        let normalized = s.replacingOccurrences(of: "\u{200f}", with: "").replacingOccurrences(of: "\u{200e}", with: "")
        var remaining = normalized
        let matches = normalized.groups(pattern)
        var candidates = [(Decimal, String)]()
        for match in matches {
            guard let r = remaining.range(of: match[0]) else { continue }
            let context = String(remaining[..<r.lowerBound].suffix(80))
            remaining = String(remaining[r.upperBound...])
            guard let v = decimal(match[2] + match[3]) else {
                uncertain = true
                continue
            }
            let token = match[1] + match[4]
            let code =
                ["دولار": "USD", "$": "USD", "ريال": "SAR", "درهم": "AED", "€": "EUR"][token]
                ?? (currencies.contains(token.uppercased()) ? token.uppercased() : "EGP")
            if context.matches(#"(?:رصيد|balance|available limit|المتاح)[^0-9]{0,55}$"#)
                && !context.matches(
                    #"(?:خصم|سحب|تم اضافه|شراء|credited|debited|transaction|payment|purchase|مبلغ)[^0-9]{0,25}$"#)
            {
                if balance != nil { uncertain = true }
                if !candidates.isEmpty && currency != code { uncertain = true }
                balance = context.clean.hasSuffix("-") ? -v : v
                currency = code
            } else {
                if context.clean.hasSuffix("-") { uncertain = true }
                candidates.append((v, code))
            }
        }
        if candidates.count == 1 {
            if balance != nil && currency != candidates[0].1 {
                uncertain = true
                balance = nil
            }
            amount = candidates[0].0
            currency = candidates[0].1
        } else if candidates.count > 1 {
            uncertain = true
        }
        if matches.isEmpty {
            let values = s.groups(
                #"(?:مبلغ|بمبلغ|amount|رصيدك الحالي|الرصيد الحالي|balance)\s*[:=]?\s*([0-9]+(?:[.,][0-9]+)*)"#)
            if values.count == 1, let m = values.first {
                if m[0].matches("رصيد|balance") { balance = decimal(m[1]) } else { amount = decimal(m[1]) }
                uncertain = true
            }
        }
        if request { balance = nil }
        if party == nil {
            let who = input.groups(
                #"(?i)(?:\bfrom |\bat |\bto | من | الي | إلى | لدي | لدى )([\p{L}\d_ .@-]{2,60}?)(?=\s+(?:on|using|balance|ref|يوم|بتاريخ|رصيد|بمبلغ|الرصيد)\b|[,،\n]|$)"#
            )
            if let merchant = who.first?[1].clean, !merchant.matches(#"^\d+$|حسابك|رصيدك|your account"#) {
                party = merchant
            }
        }
    }
    var heading: String {
        if blocked { return L("عملية غير مؤكدة", "Unconfirmed activity") }
        if request { return sent ? L("طلب تحصيل أرسلته", "Request you sent") : L("طلب دفع وارد", "Payment requested") }
        if amount == nil && balance != nil { return L("تحديث الرصيد", "Balance update") }
        return direction?.name ?? L("راجع التنبيه", "Review alert")
    }
}
extension Ledger {
    func classify(_ e: inout Entry) {
        let text = [e.rawText, e.merchant, e.note].compactMap { $0 }.joined(separator: " ")
        let salary = prefs.salary
        if !prefs.disabled.contains("salary"), e.direction == .income, !salary.payer.clean.isEmpty,
            text.key.contains(salary.payer.key), let value = converted(e.amount, e.currency),
            salary.exact ? value.rounded() == salary.amount : value >= salary.amount
        {
            e.category = "مرتب"
            e.purpose = "OTHER"
            return
        }
        guard !prefs.disabled.contains("categorizer") else { return }
        if let rule = prefs.taxonomy.rules.first(where: {
            $0.matches($0.m == false ? (e.merchant ?? "") : text, e.direction)
        }) {
            e.category = rule.c
            e.purpose = rule.p?.isEmpty == false ? rule.p : (prefs.taxonomy.purposes[rule.c] ?? "OTHER")
            if let name = rule.n, !name.isEmpty { e.merchant = name }
        } else if e.direction == .income {
            e.category = text.key.matches("مرتب|راتب|salary|payroll") ? "مرتب" : "دخل"
        } else {
            let normalized = text.key
            if let rule = android.rules.first(where: { r in r.words.contains { normalized.contains($0.key) } }) {
                e.category = rule.category
                e.purpose = prefs.taxonomy.purposes[rule.category] ?? rule.purpose
            }
        }
    }
    func review(_ i: Insight) -> Entry {
        let p = Capture(i.body)
        var e = draft(p.direction ?? .expense)
        e.accountId = prefs.autoAccounts[i.agentId]
        if account(e.accountId)?.hidden == true || account(e.accountId)?.currency != p.currency { e.accountId = nil }
        e.amount = p.amount ?? 0
        e.balanceAfter = p.balance
        e.currency = p.currency
        e.timestamp = i.timestamp
        e.source = i.agentId == "instapay" ? "NOTIFICATION" : "SMS"
        e.agentId = i.agentId
        e.rawText = i.body
        e.fingerprint = i.dedupKey
        e.merchant = p.party ?? sources[i.agentId]
        classify(&e)
        return e
    }
    func possibleDuplicate(_ e: Entry) -> Entry? {
        transactions.first { other in
            other.amount == e.amount && other.currency == e.currency && other.direction == e.direction
                && abs(other.timestamp - e.timestamp) < 180000
                && (other.rawText != nil || other.accountId == e.accountId)
        }
    }
    func matchingRequests(_ entry: Entry) -> [Insight] {
        insights.filter { i in
            guard i.isRequest && i.waiting && i.timestamp <= entry.timestamp else { return false }
            let p = Capture(i.body)
            return p.amount == entry.amount && p.currency == entry.currency
                && (p.sent ? entry.direction == .income : entry.direction == .expense)
        }
    }
    mutating func book(_ entry: Entry, insight: Int, useBalance: Bool) {
        var e = entry
        if let index = accounts.firstIndex(where: { $0.id == e.accountId && $0.currency == e.currency }) {
            if let at = accounts[index].balanceAt, at >= e.timestamp {
                e.affectsBalance = false
            } else if useBalance, let value = e.balanceAfter {
                accounts[index].balance = value
                accounts[index].balanceAt = e.timestamp
                accounts[index].balanceKnown = true
                e.affectsBalance = false
            }
        }
        save(e)
        for j in insights.indices where insights[j].id == insight || insights[j].id == e.requestID {
            insights[j].resolved = true
        }
    }
    mutating func ingest(text: String, date: Date, id: UUID, trusted: Bool) {
        let p = Capture(text)
        guard !Capture.sensitive(text), !text.clean.isEmpty, !prefs.disabled.contains(p.agent) else { return }
        let key = (p.request ? "instapay_request|" : "import|") + id.uuidString
        guard
            !insights.contains(where: { $0.dedupKey == key || ($0.body == text && abs($0.timestamp - date.ms) < 10000) }
            )
        else { return }
        let item = Insight(
            id: insights.nextID, agentId: p.agent, title: p.heading, body: text, timestamp: date.ms, dedupKey: key)
        insights.append(item)
        guard trusted, p.agent != "other_banks", !p.blocked, !p.request, !p.uncertain,
            let account = account(prefs.autoAccounts[p.agent]), account.hidden != true,
            account.currency == p.currency, (account.balanceAt ?? 0) < date.ms
        else { return }
        if let amount = p.amount, amount > 0, p.direction != nil {
            var e = review(item)
            guard possibleDuplicate(e) == nil else { return }
            let matches = matchingRequests(e)
            if matches.count == 1, let match = matches.first, let party = p.party, party.hasSuffix("@instapay"),
                Capture(match.body).party == party
            {
                e.requestID = match.id
            }
            book(e, insight: item.id, useBalance: true)
        } else if p.amount == nil, p.balance != nil, p.direction == nil {
            setBalance(item, account.id)
        }
    }
    mutating func setBalance(_ i: Insight, _ account: Int) {
        let p = Capture(i.body)
        guard !p.request, !p.blocked, let value = p.balance,
            let a = accounts.firstIndex(where: { $0.id == account && $0.currency == p.currency }),
            (accounts[a].balanceAt ?? 0) < i.timestamp
        else { return }
        accounts[a].balance = value
        accounts[a].balanceKnown = true
        accounts[a].balanceAt = i.timestamp
        if let j = insights.firstIndex(where: { $0.id == i.id }) { insights[j].resolved = true }
    }
    mutating func monitor() {
        let now = Date.now
        let today = now.day.ms
        func notice(_ agent: String, _ key: String, _ title: String, _ body: String) -> Insight? {
            if prefs.disabled.contains(agent) || insights.contains(where: { $0.dedupKey == key }) { return nil }
            return Insight(
                id: insights.nextID, agentId: agent, title: title, body: body, severity: 1, timestamp: now.ms,
                dedupKey: key)
        }
        for b in budgets where b.limit > 0 {
            let amount = budgetSpent(b.category, month: now)
            let level = amount >= b.limit ? 100 : (amount >= b.limit * 0.8 ? 80 : 0)
            if level > 0,
                let n = notice(
                    "budget", "budget|\(now.month.ms)|\(b.category)|\(level)", purposeName(b.category) + " · \(level)%",
                    L("استهلاك الميزانية", "Budget used") + " · \(amount.rounded().raw) / \(b.limit.raw) EGP")
            {
                insights.append(n)
            }
        }
        for a in accounts where a.counts && prefs.low > 0 {
            if let amount = converted(a.balance, a.currency), amount < prefs.low,
                let n = notice("balance_guard", "low|\(a.id)|\(today)", L("رصيد منخفض", "Low balance"), a.name)
            {
                insights.append(n)
            }
        }
        if let (deadline, paid) = salaryDate(), !paid, deadline <= now.offset(2, .day),
            let n = notice(
                "salary", "salary|\(deadline.ms)",
                deadline < now.day ? L("المرتب متأخر", "Salary overdue") : L("ميعاد المرتب", "Payday"),
                prefs.salary.payer)
        {
            insights.append(n)
        }
        let expenses = visibleEntries.filter {
            $0.personal && $0.direction == .expense && $0.date >= now.month.offset(-2)
        }
        for e in expenses where e.date >= now.day {
            if prefs.large > 0, let value = converted(e.amount, e.currency), value >= prefs.large,
                let n = notice("anomaly", "large|\(e.id)|\(e.timestamp)", L("مصروف كبير", "Large expense"), e.label)
            {
                insights.append(n)
            }
            if let merchant = e.merchant, !merchant.clean.isEmpty,
                expenses.contains(where: {
                    $0.merchant == merchant && $0.amount == e.amount && $0.currency == e.currency
                        && $0.date.month == now.month.offset(-1)
                }),
                let n = notice(
                    "subscriptions", "repeat|\(merchant)|\(now.month.ms)",
                    L("دفعة شهرية متكررة", "Recurring monthly payment"), merchant)
            {
                insights.append(n)
            }
        }
    }
}

extension Ledger {
    var repairCandidates: [Entry] {
        visibleEntries.filter { e in
            guard e.amountEdited != true, e.linkedIDs == nil, e.requestID == nil, let raw = e.rawText else {
                return false
            }
            let p = Capture(raw)
            guard !p.request, !p.blocked, !p.uncertain, p.currency == e.currency, p.direction == e.direction,
                let amount = p.amount, amount > 0
            else { return false }
            return amount != e.amount
        }
    }
    func pendingAuto(_ i: Insight) -> Bool {
        guard i.waiting, i.dedupKey.hasPrefix("import|"), i.agentId != "other_banks",
            !prefs.disabled.contains(i.agentId),
            let a = account(prefs.autoAccounts[i.agentId]), a.hidden != true, (a.balanceAt ?? 0) < i.timestamp
        else { return false }
        let p = Capture(i.body)
        guard !p.request, !p.blocked, !p.uncertain, p.currency == a.currency else { return false }
        if p.amount == nil { return p.balance != nil && p.direction == nil }
        return p.direction != nil && (p.amount ?? 0) > 0 && possibleDuplicate(review(i)) == nil
    }
    mutating func applyRepairs(_ ids: Set<Int>, _ corrections: Set<Int>) {
        for var e in repairCandidates where corrections.contains(e.id) {
            guard let amount = Capture(e.rawText ?? "").amount else { continue }
            e.amount = amount
            save(e)
        }
        for item in insights.sorted(by: { $0.timestamp < $1.timestamp })
        where ids.contains(item.id) && pendingAuto(item) {
            let e = review(item)
            if e.amount > 0 {
                book(e, insight: item.id, useBalance: true)
            } else if let id = e.accountId {
                setBalance(item, id)
            }
        }
    }
}
