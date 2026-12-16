import Charts
import SwiftUI

struct FlowSummary: View {
    let entries: [Entry]
    var companyOnly = false
    var allActivity = false
    var emptyCurrency = "EGP"
    var body: some View {
        let groups = Dictionary(
            grouping: entries.filter { allActivity || (companyOnly ? $0.company : $0.personal) }, by: \.currency)
        VStack(spacing: 14) {
            if companyOnly {
                Label(L("مصاريف الشركة فقط", "Company expenses only"), systemImage: "briefcase").font(
                    .subheadline.bold())
            }
            ForEach(groups.isEmpty ? [emptyCurrency] : groups.keys.sorted(), id: \.self) { code in
                let list = groups[code] ?? []
                let income = list.filter { $0.direction == .income }.reduce(Decimal.zero) { $0 + $1.amount }
                let expense = list.filter { $0.direction == .expense }.reduce(Decimal.zero) { $0 + $1.amount }
                HStack(spacing: 7) {
                    value(L("الداخل", "In"), income, code, .mintInk)
                    Divider()
                    value(L("الخارج", "Out"), expense, code, .primary)
                    Divider()
                    value(L("الصافي", "Net"), income - expense, code, income >= expense ? .mintInk : .red)
                }.fixedSize(horizontal: false, vertical: true)
                if income > 0 && !allActivity {
                    ProgressView(value: min(1, (expense / income).double)).tint(expense > income ? .red : .mintInk)
                    Text(
                        L("نسبة التوفير", "Savings rate") + " · " + ((1 - expense / income) * 100).rounded(1).raw + "%"
                    ).font(.caption).foregroundStyle(.secondary)
                }
            }
        }.card()
    }
    func value(_ name: String, _ value: Decimal, _ code: String, _ color: Color) -> some View {
        VStack(spacing: 7) {
            Text(name).font(.caption).foregroundStyle(.secondary)
            DisplayMoney(value, code).font(.subheadline.bold()).foregroundStyle(color)
        }.frame(maxWidth: .infinity)
    }
}
struct MonthBar: View {
    @EnvironmentObject var store: Store
    @State var open = false
    var body: some View {
        HStack {
            HStack {
                Button {
                    store.filter = store.filter.shifted(-1)
                } label: {
                    Image(systemName: "chevron.backward").frame(width: 40, height: 46)
                }
                Spacer()
                Button {
                    store.filter.month = .now.month
                    store.filter.period = 0
                } label: {
                    if store.filter.period == 0 {
                        Text(store.filter.month, format: .dateTime.month(.wide).year())
                    } else {
                        if store.filter.period == 2 {
                            Text(
                                store.filter.start.geebakDate(date: .numeric, time: .omitted) + " – "
                                    + store.filter.end.geebakDate(date: .numeric, time: .omitted)
                            ).font(.caption)
                        } else {
                            Text(
                                TxnFilter.periodTitles.indices.contains(store.filter.period)
                                    ? TxnFilter.periodTitles[store.filter.period] : "")
                        }
                    }
                }.foregroundStyle(.primary).font(.subheadline.bold())
                Spacer()
                Button {
                    store.filter = store.filter.shifted(1)
                } label: {
                    Image(systemName: "chevron.forward").frame(width: 40, height: 46)
                }
            }.background(Color.paper, in: RoundedRectangle(cornerRadius: 16))
            Button {
                open = true
            } label: {
                Label(L("فلترة", "Filter"), systemImage: "slider.horizontal.3").font(.subheadline.bold()).padding(
                    .horizontal
                ).frame(height: 46).background(Color.paper, in: RoundedRectangle(cornerRadius: 16))
            }
        }.sheet(isPresented: $open) { FilterView(value: store.filter) }
    }
}
struct FilterView: View {
    @EnvironmentObject var store: Store
    @State var value: TxnFilter
    @State var name = ""
    var body: some View {
        NavigationStack {
            Form {
                if !store.db.prefs.filters.isEmpty {
                    Section(L("فلاتر محفوظة", "Saved filters")) {
                        ForEach(store.db.prefs.filters.keys.sorted(), id: \.self) { key in
                            Button(key) {
                                if let f = store.db.prefs.filters[key] {
                                    value = f
                                    value.expandSelections()
                                }
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    store.update { $0.prefs.filters.removeValue(forKey: key) }
                                } label: {
                                    Image(systemName: "trash")
                                }
                            }
                        }
                    }
                }
                Picker(L("الفترة", "Period"), selection: $value.period) {
                    ForEach(TxnFilter.periodTitles.indices, id: \.self) { n in Text(TxnFilter.periodTitles[n]).tag(n) }
                }
                if value.period == 0 {
                    DatePicker(
                        L("شهر يضم اليوم", "Month containing"), selection: $value.month, displayedComponents: .date)
                }
                if value.period == 2 {
                    DatePicker(L("من", "From"), selection: $value.start, displayedComponents: .date)
                    DatePicker(
                        L("إلى", "To"), selection: $value.end, in: value.start.day..., displayedComponents: .date)
                }
                TextField(L("اسم، ملاحظة أو رقم فاتورة", "Name, note or invoice number"), text: $value.query)
                MultiFilter(
                    title: L("الحسابات", "Accounts"),
                    options: store.db.visibleAccounts.map { ($0.id, $0.name) } + [(-1, L("بدون حساب", "No account"))],
                    selection: $value.multiAccounts)
                Picker(L("الاتجاه", "Direction"), selection: $value.direction) {
                    Text(L("الكل", "All")).tag(Direction?.none)
                    ForEach(Direction.allCases, id: \.self) { d in Text(d.name).tag(Optional(d)) }
                }
                choices(L("العملة", "Currency"), $value.currency, currencies)
                MultiFilter(
                    title: L("الأغراض", "Purposes"), options: purposes.map { ($0, purposeName($0)) },
                    selection: $value.multiPurposes)
                MultiFilter(
                    title: L("التصنيفات", "Categories"), options: store.db.allCategories.map { ($0, T($0)) },
                    selection: $value.multiCategories)
                MultiFilter(
                    title: L("المصادر", "Sources"),
                    options: [
                        ("MANUAL", L("يدوي", "Manual")), ("SMS", L("رسائل", "SMS")),
                        ("NOTIFICATION", L("إشعارات", "Notifications")),
                    ], selection: $value.multiSources)
                Toggle(
                    L("المخفي فقط", "Only excluded"),
                    isOn: Binding(get: { value.onlyExcluded == true }, set: { value.onlyExcluded = $0 }))
                Toggle(
                    L("الدخل من غير إيداعات الصناديق", "Income without pocket top-ups"),
                    isOn: Binding(get: { value.realIncome == true }, set: { value.realIncome = $0 }))
                AmountField(label: L("الحد الأدنى", "Minimum"), value: $value.min)
                AmountField(label: L("الحد الأقصى", "Maximum"), value: $value.max)
                Toggle(L("إظهار المستبعد", "Include excluded"), isOn: $value.excluded)
                Toggle(
                    L("حدود المبلغ بالجنيه المصري", "Amount limits in EGP"),
                    isOn: Binding(get: { value.amountInEGP == true }, set: { value.amountInEGP = $0 }))
                Toggle(
                    L("مصاريف الشركة فقط", "Company expenses only"),
                    isOn: Binding(get: { value.companyOnly == true }, set: { value.companyOnly = $0 }))
                if value.companyOnly != true {
                    Toggle(L("إظهار مصاريف الشركة", "Include company"), isOn: $value.company)
                }
                TextField(L("اسم لحفظ الفلتر (اختياري)", "Filter name to save (optional)"), text: $name)
                Button(L("مسح الفلاتر", "Reset filters")) { value = TxnFilter() }
            }.onAppear { value.expandSelections() }.navigationTitle(L("فلترة", "Filters")).toolbar {
                EditBar {
                    if !name.clean.isEmpty && !store.update({ $0.prefs.filters[name.clean] = value }) { return false }
                    store.filter = value
                    return true
                }
            }
        }
    }
    func choices(_ label: String, _ selected: Binding<String>, _ keys: [String]) -> some View {
        Picker(label, selection: selected) {
            Text(L("الكل", "All")).tag("")
            ForEach(keys, id: \.self) { k in Text(purposes.contains(k) ? purposeName(k) : T(k)).tag(k) }
        }
    }
}
struct Transactions: View {
    @EnvironmentObject var store: Store
    @State var editor: Entry?
    @State var selection = Set<Int>()
    @State var picking = false
    var body: some View {
        let entries = store.filter.apply(store.db.visibleEntries, prefs: store.db.prefs).sorted {
            $0.timestamp > $1.timestamp
        }
        let groups = Dictionary(grouping: entries, by: { $0.date.day })
        CanvasPage {
            HStack {
                Text(L("العمليات", "Activity")).font(.title.bold())
                Spacer()
                Button(picking ? L("إلغاء", "Cancel") : L("تحديد", "Select")) {
                    picking.toggle()
                    selection = []
                }
                Button {
                    editor = store.db.draft()
                } label: {
                    Image(systemName: "plus").iconStyle()
                }
            }
            MonthBar()
            HStack {
                Image(systemName: "magnifyingglass")
                TextField(L("ابحث في العمليات", "Search transactions"), text: $store.filter.query)
                if !store.filter.query.isEmpty {
                    Button {
                        store.filter.query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                    }
                }
            }.foregroundStyle(.secondary).card(12)
            FlowSummary(entries: entries, companyOnly: store.filter.companyOnly == true)
            if picking {
                HStack {
                    Button(L("الكل", "All")) { selection = Set(entries.map(\.id)) }
                    Spacer()
                    Button(L("للشركة", "Company")) { bulk(true) }
                    Button(L("إخفاء أو إظهار", "Hide or show")) { bulk(false) }
                }.disabled(entries.isEmpty).font(.subheadline).card()
            } else {
                Button {
                    store.path.append(.company)
                } label: {
                    Label(L("مصاريف الشركة", "Company expenses"), systemImage: "briefcase.fill").font(
                        .subheadline.bold())
                }
            }
            if entries.isEmpty {
                EmptyRow(icon: "receipt", label: L("مفيش عمليات مطابقة", "No matching transactions")).card()
            }
            ForEach(groups.keys.sorted(by: >), id: \.self) { day in
                let list = groups[day] ?? []
                SectionTitle(title: day.geebakDate(date: .abbreviated, time: .omitted)) {
                    if let code = list.first?.currency, list.allSatisfy({ $0.currency == code }) {
                        DisplayMoney(list.filter(store.filter.counted).reduce(0) { $0 + $1.signed }, code)
                            .foregroundStyle(
                                .secondary)
                    }
                }
                VStack(spacing: 14) {
                    ForEach(list) { e in
                        if e.id != list.first?.id { Divider() }
                        Button {
                            if !picking {
                                editor = e
                            } else if selection.contains(e.id) {
                                selection.remove(e.id)
                            } else {
                                selection.insert(e.id)
                            }
                        } label: {
                            HStack {
                                if picking {
                                    Image(systemName: selection.contains(e.id) ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(.tint)
                                }
                                EntryRow(entry: e, account: store.db.account(e.accountId), showEquivalent: true)
                            }
                        }.buttonStyle(.plain)
                    }
                }.card()
            }
        }.sheet(item: $editor) { EntryEditor(entry: $0) }
    }
    func bulk(_ company: Bool) {
        store.update { value in
            for i in value.transactions.indices
            where selection.contains(value.transactions[i].id)
                && store.filter.accepts(value.transactions[i], prefs: value.prefs)
            {
                var e = value.transactions[i]
                if company {
                    if e.direction == .expense { e.reimbursable = true }
                } else {
                    e.affectsBalance = e.booked
                    e.excluded = e.excluded != true
                }
                value.transactions[i] = e
            }
        }
        picking = false
        selection = []
    }
}
struct Reports: View {
    @EnvironmentObject var store: Store
    @State private var editor: Entry?
    @State var mode = 0
    @State var file: SharedFile?
    @AppStorage("hideBalances") var hidden = false
    var body: some View {
        var applied: TxnFilter {
            var f = store.filter
            if mode == 1 {
                f.company = true
                f.excluded = true
            }
            return f
        }
        let all = applied.apply(store.db.visibleEntries, prefs: store.db.prefs)
        let groups = Dictionary(grouping: mode == 1 ? all : all.filter(store.filter.counted), by: \.currency)
        CanvasPage {
            HStack {
                Text(L("التقارير", "Reports")).font(.title.bold())
                Spacer()
                Button {
                    store.path.append(.budget)
                } label: {
                    Image(systemName: "target").iconStyle()
                }
                Menu {
                    Button("CSV") { export(all, "csv") }
                    Button("Excel") { export(all, "xlsx") }
                    Button("PDF") { export(all, "pdf") }
                } label: {
                    Image(systemName: "square.and.arrow.up").iconStyle()
                }.disabled(all.isEmpty)
            }
            MonthBar()
            Picker("", selection: $mode) {
                Text(L("الداخل والخارج", "Cash flow")).tag(0)
                Text(L("الحسابات", "Accounts")).tag(1)
                Text(L("تحليل", "Analysis")).tag(2)
            }.pickerStyle(.segmented)
            if mode == 1 {
                Text(
                    L(
                        "حركة كل حساب تشمل التحويلات بين حساباتك ومصاريف الشركة، من غير تغيير إجمالي مصاريفك الشخصية.",
                        "Account activity includes transfers and company expenses. Personal totals stay separate.")
                )
                .font(.footnote).foregroundStyle(.secondary)
            } else {
                FlowSummary(entries: all, companyOnly: store.filter.companyOnly == true)
                Comparison(entries: all, filter: store.filter)
            }
            if groups.isEmpty {
                EmptyRow(
                    icon: "chart.bar",
                    label: L("مفيش عمليات مطابقة في الفترة دي", "No matching activity for this period")
                ).card()
            }
            ForEach(groups.keys.sorted(), id: \.self) { k in
                let list = groups[k] ?? []
                let out = list.filter { $0.direction == .expense }
                let income = list.filter { $0.direction == .income }
                switch mode {
                case 0:
                    breakdown(L("الداخل", "Income"), income, k) { T($0.category ?? "دخل") }
                    breakdown(L("الخارج", "Expenses"), out, k) { purposeName($0.group) }
                case 1:
                    let accounts = Dictionary(grouping: list) { $0.accountId ?? -1 }
                    ForEach(accounts.keys.sorted(), id: \.self) { id in
                        let entries = accounts[id] ?? []
                        DisclosureGroup {
                            reportRows(entries)
                        } label: {
                            Text(store.db.account(id)?.name ?? L("بدون حساب", "Unassigned")).font(.headline)
                        }.card()
                        FlowSummary(entries: entries, allActivity: true)
                    }
                default:
                    if !out.isEmpty && !hidden { chart(out, k) }
                    breakdown(L("أكتر الأماكن", "Top merchants"), out, k) { $0.label }
                    NavigationLink(value: Page.budget) {
                        ToolRow(title: L("الميزانيات", "Budgets"), subtitle: "", icon: "target").card()
                    }.buttonStyle(.plain)
                }
            }
            if mode == 0 && store.filter.companyOnly != true {
                var f: TxnFilter {
                    var x = store.filter
                    x.company = true
                    x.excluded = true
                    return x
                }
                let other = f.apply(store.db.visibleEntries, prefs: store.db.prefs).filter { !$0.personal }
                ForEach(Set(other.map(\.currency)).sorted(), id: \.self) { k in
                    breakdown(
                        L("برّه الحساب", "Outside totals"),
                        other.filter { $0.currency == k && !($0.category == transfer && $0.direction == .income) }, k
                    ) { $0.company ? L("الشركة", "Company") : T($0.category ?? "أخرى") }
                }
            }
        }.sheet(item: $file) { ShareView(url: $0.url) }
            .sheet(item: $editor) { EntryEditor(entry: $0) }
    }
    func reportRows(_ entries: [Entry]) -> some View {
        ForEach(entries.sorted { $0.timestamp > $1.timestamp }) { e in
            Button {
                editor = e
            } label: {
                EntryRow(entry: e, account: store.db.account(e.accountId), showEquivalent: true).padding(.top, 6)
            }.buttonStyle(.plain).accessibilityIdentifier("report.entry." + String(e.id))
        }
    }
    func chart(_ list: [Entry], _ code: String) -> some View {
        let groups = Dictionary(grouping: list) { store.filter.period == 1 ? $0.date.month : $0.date.day }
        return VStack(alignment: .leading) {
            Text(L("المصاريف", "Spending") + " · " + code).font(.headline)
            Chart(groups.keys.sorted(), id: \.self) { date in
                BarMark(
                    x: .value("Date", date, unit: store.filter.period == 1 ? .month : .day),
                    y: .value("Amount", (groups[date] ?? []).reduce(0.0) { $0 + $1.amount.double })
                )
                .foregroundStyle(Color.mintInk.gradient).cornerRadius(5)
            }.frame(height: 175)
        }.card()
    }
    @ViewBuilder func breakdown(_ title: String, _ entries: [Entry], _ code: String, _ key: (Entry) -> String)
        -> some View
    {
        let grouped = Dictionary(grouping: entries, by: key)
        let sums = grouped.mapValues { $0.reduce(Decimal.zero) { $0 + $1.amount } }
        if !entries.isEmpty {
            VStack(spacing: 12) {
                HStack {
                    Text(title)
                    Spacer()
                    DisplayMoney(entries.reduce(0) { $0 + $1.amount }, code)
                }.font(.headline)
                ForEach(sums.keys.sorted { (sums[$0] ?? 0) > (sums[$1] ?? 0) }, id: \.self) { name in
                    Divider()
                    DisclosureGroup {
                        reportRows(grouped[name] ?? [])
                    } label: {
                        HStack {
                            Text(name)
                            Spacer()
                            DisplayMoney(sums[name] ?? 0, code).bold()
                        }.font(.subheadline)
                    }
                }
            }.card()
        }
    }
    func export(_ entries: [Entry], _ ext: String) {
        let header = [
            L("التاريخ", "Date"), L("الوصف", "Description"), L("الحساب", "Account"), L("التصنيف", "Category"),
            L("المبلغ", "Amount"), L("العملة", "Currency"), L("ملاحظات", "Notes"),
        ]
        let rows = entries.sorted { $0.timestamp > $1.timestamp }.map { e in
            [
                e.date.geebakDate(date: .numeric, time: .omitted), e.label, store.db.account(e.accountId)?.name ?? "",
                T(e.category ?? ""), e.signed.raw, e.currency, e.note ?? "",
            ]
        }
        do { file = try SharedFile.make("Geebak", ext, [header] + rows, numeric: [4]) } catch {
            store.error = error.localizedDescription
        }
    }
}
struct Budgets: View {
    @EnvironmentObject var store: Store
    @State var limits: [String: String] = [:]
    @Environment(\.dismiss) var dismiss
    var body: some View {
        Form {
            ForEach(purposes, id: \.self) { p in
                Section(purposeName(p)) {
                    let spend = store.db.budgetSpent(p, month: .now)
                    AmountField(
                        label: L("الحد الشهري بالجنيه", "Monthly limit · EGP"),
                        value: Binding(get: { limits[p] ?? "" }, set: { limits[p] = $0 }))
                    if let limit = decimal(limits[p] ?? ""), limit > 0 {
                        ProgressView(value: min(1, (spend / limit).double)).tint(spend >= limit ? .red : .mintInk)
                    }
                    LabeledContent(L("المصروف", "Spent")) { Money(spend) }
                }
            }
            Text(
                L(
                    "الحساب بالجنيه للعملات اللي ليها سعر صرف. التنبيه عند ٨٠٪ و١٠٠٪.",
                    "Only currencies with rates count. Alerts at 80% and 100%.")
            ).font(.caption)
        }.navigationTitle(L("الميزانيات", "Budgets")).onAppear {
            for b in store.db.budgets { limits[b.category] = b.limit.raw }
        }
        .toolbar {
            Button(L("حفظ", "Save")) {
                if store.update({ db in
                    db.budgets = limits.compactMap { key, value in
                        guard let n = decimal(value), n > 0 else { return nil }
                        return Budget(category: key, limit: n)
                    }
                }) {
                    dismiss()
                }
            }.disabled(limits.values.contains { !$0.isEmpty && (decimal($0) ?? -1) < 0 })
        }
    }
}

struct MultiFilter<Key: Hashable>: View {
    let title: String
    let options: [(Key, String)]
    @Binding var selection: Set<Key>?
    var body: some View {
        DisclosureGroup {
            ForEach(options, id: \.0) { option in
                Button {
                    var s = selection ?? []
                    if !s.insert(option.0).inserted { s.remove(option.0) }
                    selection = s.isEmpty ? nil : s
                } label: {
                    HStack {
                        Text(option.1)
                        Spacer()
                        Image(systemName: selection?.contains(option.0) == true ? "checkmark.circle.fill" : "circle")
                    }
                }
            }
        } label: {
            LabeledContent(title, value: selection?.isEmpty == false ? "\(selection?.count ?? 0)" : L("الكل", "All"))
        }
    }
}
struct Comparison: View {
    @EnvironmentObject var store: Store
    let entries: [Entry]
    let filter: TxnFilter
    var body: some View {
        if filter.period != 1 {
            let prev = filter.shifted(-1, comparison: true)
            let before = prev.apply(store.db.visibleEntries, prefs: store.db.prefs).filter(filter.counted)
            let now = entries.filter(filter.counted)
            let codes = Set((before + now).map(\.currency)).sorted()
            if !codes.isEmpty {
                DisclosureGroup {
                    if let range = prev.bounds() {
                        Text(
                            range.lowerBound.geebakDate(date: .numeric, time: .omitted) + " – "
                                + range.upperBound.offset(-1, .day).geebakDate(date: .numeric, time: .omitted)
                        ).font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(codes, id: \.self) { code in
                        ForEach(Direction.allCases, id: \.self) { dir in
                            let a = sum(before, code, dir)
                            let b = sum(now, code, dir)
                            HStack {
                                Text(dir.name)
                                Spacer()
                                DisplayMoney(a, code)
                                Image(systemName: "arrow.forward")
                                DisplayMoney(b, code).bold()
                            }.font(.footnote).padding(.top, 8)
                            LabeledContent(L("الفرق", "Change")) {
                                DisplayMoney(b - a, code, plus: true).foregroundStyle(
                                    (b >= a) == (dir == .income) ? Color.mintInk : Color.orange)
                            }.font(.caption)
                        }
                    }
                } label: {
                    Label(L("مقارنة بالفترة السابقة", "Compare with previous period"), systemImage: "chart.bar.xaxis")
                        .font(.subheadline.bold())
                }.card()
            }
        }
    }
    func sum(_ entries: [Entry], _ c: String, _ d: Direction) -> Decimal {
        entries.filter { $0.direction == d && $0.currency == c }.reduce(0) { $0 + $1.amount }
    }
}
