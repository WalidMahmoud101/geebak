import SwiftUI

struct Home: View {
    @EnvironmentObject var store: Store
    @State private var editor: Entry?
    @State private var account: Account?
    @AppStorage("language") private var language = "system"
    @AppStorage("displayCode") var code = "AUTO"
    var db: Ledger { store.db }
    var body: some View {
        CanvasPage {
            header
            BalanceHero(code: $code)
            HStack(spacing: 8) {
                action(L("مصروف", "Expense"), "minus", .orange) { editor = db.draft() }
                action(L("إضافة فلوس", "Add money"), "plus", .mintInk) { editor = db.draft(.income) }
                let count = db.visibleEntries.filter { $0.company && $0.reimbursedAt == nil }.count
                action(L("الشركة", "Company") + (count > 0 ? " (\(count))" : ""), "briefcase.fill", .indigo) {
                    store.path.append(.company)
                }
            }
            services
            if let latest = db.insights.last(where: { $0.waiting && !$0.isRequest && !$0.dedupKey.hasPrefix("import|") }
            ) {
                NavigationLink(value: Page.inbox) {
                    ToolRow(
                        title: latest.displayTitle, subtitle: latest.displayBody, icon: "bell.badge.fill",
                        color: .orange
                    ).card()
                }.buttonStyle(.plain)
            }
            SectionTitle(title: L("فلوسك في كل حساب", "Your accounts")) {
                Button(L("الكل", "All")) { store.visit(3) }
            }
            VStack(spacing: 14) {
                if db.visibleAccounts.isEmpty {
                    Button {
                        account = db.blankAccount
                    } label: {
                        ToolRow(
                            title: L("ضيف أول حساب", "Add your first account"),
                            subtitle: L("بنك، محفظة، كارت أو كاش", "Bank, wallet, card or cash"), icon: "plus")
                    }
                }
                let groups = db.institutions
                ForEach(groups.prefix(5)) { group in
                    if group.id != groups.first?.id { Divider() }
                    AccountGroup(group: group, selection: $account, compact: true)
                }
            }.buttonStyle(.plain).card()
            SectionTitle(title: L("حسابات الشهر", "This month")) {
                Button(L("التقارير", "Reports")) {
                    store.filter = TxnFilter()
                    store.visit(2)
                }
            }
            let month = db.visibleEntries.filter { $0.date.month == Date.now.month && $0.personal }
            MonthlyPockets(entries: month, editor: $editor)
            FlowSummary(entries: month)
            SectionTitle(title: L("آخر العمليات", "Recent transactions")) {
                Button(L("الكل", "All")) { store.choose() }
            }
            let recent = db.visibleEntries.filter(\.personal).sorted { $0.timestamp > $1.timestamp }.prefix(6)
            VStack(spacing: 13) {
                if recent.isEmpty {
                    EmptyRow(
                        icon: "receipt",
                        label: L("هنا هتلاقي الدخل والمصاريف.", "Your income and expenses will appear here."))
                }
                ForEach(recent) { e in
                    if e.id != recent.first?.id { Divider() }
                    Button {
                        editor = e
                    } label: {
                        EntryRow(entry: e, account: db.account(e.accountId), showEquivalent: true)
                    }
                }
            }.buttonStyle(.plain).card()
        }
        .sheet(item: $editor) { EntryEditor(entry: $0) }
        .sheet(item: $account) { AccountOverview(initial: $0) }
    }
    var header: some View {
        HStack(spacing: 9) {
            Button {
                store.path.append(.about)
            } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Text(L("جيبك", "Geebak")).font(.system(.title, design: .rounded, weight: .heavy))
                    Text(
                        Calendar.current.component(.hour, from: .now) < 12
                            ? L("صباح الخير", "Good morning") : L("يومك سعيد", "Have a good day")
                    ).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button {
                language = arabic ? "en" : "ar"
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "globe")
                    Text(L("EN", "عربي")).font(.subheadline.bold())
                }.frame(minHeight: 44).padding(.horizontal, 5)
            }.accessibilityLabel(L("Switch to English", "تغيير اللغة للعربية"))
                .accessibilityIdentifier("home.language")
            Button {
                store.path.append(.agents)
            } label: {
                Image(systemName: "cpu").iconStyle()
            }.accessibilityLabel(L("الوكلاء", "Agents"))
            Button {
                store.path.append(.settings)
            } label: {
                Image(systemName: "gearshape").iconStyle()
            }.accessibilityLabel(L("الإعدادات", "Settings")).accessibilityIdentifier("home.settings")
            Button {
                store.path.append(.inbox)
            } label: {
                Image(systemName: "bell.fill").iconStyle().overlay(alignment: .topTrailing) {
                    if db.insights.contains(where: { !$0.read && $0.waiting }) {
                        Circle().fill(.red).frame(width: 10, height: 10)
                    }
                }
            }.accessibilityLabel(L("التنبيهات", "Alerts"))
        }.buttonStyle(.plain)
    }
    func action(_ title: String, _ icon: String, _ color: Color, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            HStack(spacing: 6) {
                Image(systemName: icon).foregroundStyle(color)
                Text(title).lineLimit(1).minimumScaleFactor(0.68)
            }.font(.subheadline.bold()).frame(maxWidth: .infinity, minHeight: 49)
                .background(Color.paper, in: RoundedRectangle(cornerRadius: 16))
        }.buttonStyle(.plain)
    }
    var services: some View {
        VStack(spacing: 12) {
            let count = db.stockItems.filter(\.isOut).count
            NavigationLink(value: Page.stock) {
                ToolRow(
                    title: L("المخزون", "Inventory"),
                    subtitle: count > 0
                        ? L("قائمة الشرا · \(count)", "Shopping list · \(count)")
                        : L("حاجات البيت، قائمة الشرا وأسعار فواتيرك", "Shopping list, receipts and price history"),
                    icon: "shippingbox.fill", color: .honey)
            }
            if let (date, paid) = db.salaryDate() {
                Divider()
                NavigationLink(value: Page.salary) {
                    ToolRow(
                        title: paid
                            ? L("المرتب وصل", "Salary received")
                            : date < Date.now.day ? L("المرتب متأخر", "Salary overdue") : L("ميعاد القبض", "Payday"),
                        subtitle: db.prefs.salary.payer + " · " + date.geebakDate(date: .abbreviated, time: .omitted),
                        icon: "calendar", color: date < Date.now.day ? .red : .mintInk)
                }
            }
            Divider()
            NavigationLink(value: Page.rates) {
                HStack {
                    ToolRow(
                        title: L("الدهب والعملات", "Gold & currencies"),
                        subtitle: db.prefs.grams(21) == nil
                            ? L("سعر الصرف وحاسبة الدهب", "Exchange rates and gold calculator")
                            : L("جرام عيار ٢١", "21K per gram"), icon: "chart.line.uptrend.xyaxis", color: .honey)
                    if let gram = db.prefs.grams(21) { Money(gram).font(.footnote.bold()) }
                }
            }
            let list = db.insights.filter(\.waiting)
            Divider()
            NavigationLink(value: list.isEmpty ? Page.agents : Page.inbox) {
                ToolRow(
                    title: list.isEmpty
                        ? L("التسجيل بالاختصارات", "Shortcuts import")
                        : L("طلبات وتنبيهات · \(list.count)", "Requests & alerts · \(list.count)"),
                    subtitle: list.isEmpty
                        ? L("رسائل البنك وVF-Cash وإشعارات InstaPay", "Bank messages, VF-Cash and InstaPay")
                        : list.last?.displayTitle ?? "",
                    icon: list.isEmpty ? "bolt.fill" : "bell.badge.fill", color: .indigo)
            }
        }.buttonStyle(.plain).card()
    }
}
struct BalanceHero: View {
    @EnvironmentObject var store: Store
    @Binding var code: String
    var body: some View {
        let db = store.db
        let target = db.prefs.rate(code) == nil ? "EGP" : code
        let values = db.visibleAccounts.filter(\.counts).compactMap { db.converted($0.balance, $0.currency, target) }
        let total = values.reduce(Decimal.zero, +)
        let other = target == "EGP" ? "USD" : "EGP"
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L("إجمالي فلوسك", "Total balance")).font(.subheadline.weight(.medium))
                Button {
                    if db.prefs.rate(other) != nil { code = other } else { store.path.append(.rates) }
                } label: {
                    HStack(spacing: 4) {
                        Text(target)
                        Image(systemName: "arrow.up.arrow.down")
                    }.font(.caption2.bold()).padding(7).background(.white.opacity(0.16), in: Capsule())
                }
                Spacer()
                Eye()
            }
            Button {
                if db.prefs.rate(other) != nil { withAnimation { code = other } } else { store.path.append(.rates) }
            } label: {
                Money(total, target).font(.system(size: 36, weight: .bold, design: .rounded)).contentTransition(
                    .numericText())
            }
            if let alt = db.converted(total, target, other) {
                HStack(spacing: 4) {
                    Text("≈")
                    Money(alt, other)
                }.font(.subheadline).opacity(0.84)
            }
            Divider().overlay(.white.opacity(0.23))
            HStack {
                Text(L("الحسابات", "Accounts") + " · " + String(values.count))
                if values.count < db.visibleAccounts.count {
                    Text(
                        L(
                            "· \(db.visibleAccounts.count-values.count) خارج الإجمالي",
                            "· \(db.visibleAccounts.count-values.count) excluded")
                    ).foregroundStyle(Color.yellow)
                }
                Spacer()
                NavigationLink(value: Page.net) {
                    HStack(spacing: 5) {
                        Text(L("التفاصيل", "Details"))
                        Image(systemName: "chevron.forward")
                    }
                }
            }.font(.caption.bold())
        }.buttonStyle(.plain).hero()
    }
}
struct NetView: View {
    @State private var selected: Account?
    @EnvironmentObject var store: Store
    var body: some View {
        List {
            let totals = Dictionary(
                grouping: store.db.visibleAccounts.filter { $0.exclusion(store.db.prefs) == nil }, by: \.currency)
            Section(L("الأرصدة المؤكدة", "Confirmed balances")) {
                ForEach(totals.keys.sorted(), id: \.self) { k in
                    LabeledContent(k) { Money((totals[k] ?? []).reduce(0) { $0 + $1.balance }, k) }
                }
            }
            ForEach(store.db.visibleAccounts) { a in
                Button {
                    selected = a
                } label: {
                    AccountRow(account: a)
                }.buttonStyle(.plain)
                if a.counts && store.db.prefs.rate(a.currency) == nil {
                    NavigationLink(L("حدّث سعر الصرف عشان يتحسب", "Add exchange rate to include"), value: Page.rates)
                }
            }
            Button(L("إدارة الحسابات", "Manage accounts")) { store.visit(3) }
        }.navigationTitle(L("تفاصيل الإجمالي", "Balance breakdown")).sheet(item: $selected) {
            AccountOverview(initial: $0)
        }
    }
}

struct MonthlyPockets: View {
    @EnvironmentObject var store: Store
    let entries: [Entry]
    @Binding var editor: Entry?
    var body: some View {
        VStack(spacing: 12) {
            let income = entries.filter { $0.direction == .income && !$0.topUp }
            Button {
                var f = TxnFilter()
                f.realIncome = true
                store.filter = f
                store.visit(1)
            } label: {
                HStack {
                    BadgeIcon(icon: "banknote.fill")
                    Text(L("الدخل", "Income")).bold()
                    Spacer()
                    VStack(alignment: .trailing) {
                        ForEach(Set(income.map(\.currency)).sorted(), id: \.self) { c in
                            DisplayMoney(income.filter { $0.currency == c }.reduce(0) { $0 + $1.amount }, c, plus: true)
                                .foregroundStyle(Color.mintInk)
                        }
                        if income.isEmpty { DisplayMoney(0) }
                    }
                }.contentShape(Rectangle())
            }
            ForEach(purposes, id: \.self) { p in
                let mine = entries.filter { $0.group == p && ($0.direction == .expense || $0.topUp) }
                let budget = store.db.budgets.first { $0.category == p }?.limit ?? 0
                if !mine.isEmpty || ["HOME", "WORK"].contains(p) || budget > 0 {
                    Divider()
                    HStack {
                        Button {
                            store.choose(p, month: .now.month)
                        } label: {
                            HStack {
                                BadgeIcon(
                                    icon: [
                                        "HOME": "house.fill", "WORK": "briefcase.fill", "CAR": "car.fill",
                                        "OUTING": "fork.knife", "PERSONAL": "person.fill",
                                    ][p] ?? "square.grid.2x2.fill", color: p == "WORK" ? .blue : .mintInk)
                                Text(purposeName(p)).font(.subheadline.bold())
                                Spacer()
                                let codes = Set(mine.map(\.currency)).sorted()
                                VStack(alignment: .trailing, spacing: 3) {
                                    ForEach(codes.isEmpty ? ["EGP"] : codes, id: \.self) { c in
                                        let list = mine.filter { $0.currency == c }
                                        let spent = list.filter { $0.direction == .expense }.reduce(Decimal.zero) {
                                            $0 + $1.amount
                                        }
                                        let top = list.filter(\.topUp).reduce(Decimal.zero) { $0 + $1.amount }
                                        DisplayMoney(-spent, c).bold()
                                        if top > 0 {
                                            HStack {
                                                Text(top >= spent ? L("باقي", "Left") : L("زيادة", "Over"))
                                                DisplayMoney(abs(top - spent), c)
                                            }.foregroundStyle(.secondary).font(.caption)
                                        }
                                    }
                                }
                            }.contentShape(Rectangle())
                        }
                        Menu {
                            Button(L("إضافة للصندوق", "Top up")) { draft(p, .income) }
                            Button(L("سجّل مصروف", "Record expense")) { draft(p, .expense) }
                            Button(L("الميزانيات", "Budgets")) { store.path.append(.budget) }
                        } label: {
                            Image(systemName: "plus.circle.fill").font(.title3).foregroundStyle(.tint).padding(6)
                        }
                    }
                    if budget > 0 {
                        let spent = store.db.budgetSpent(p, month: .now)
                        ProgressView(value: min(1, (spent / budget).double)).tint(spent >= budget ? .orange : .mintInk)
                        HStack {
                            Text(L("الميزانية", "Budget"))
                            Spacer()
                            DisplayMoney(spent)
                            Text("/")
                            DisplayMoney(budget)
                        }.font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }.font(.subheadline).buttonStyle(.plain).card()
    }
    func draft(_ p: String, _ d: Direction) {
        var e = store.db.draft(d)
        e.purpose = p
        if d == .income {
            e.accountId = nil
            e.category = p == "HOME" ? "مصروف البيت" : "أخرى"
            e.currency = "EGP"
        }
        editor = e
    }
}
