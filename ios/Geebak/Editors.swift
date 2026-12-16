import SwiftUI

extension Ledger {
    var blankAccount: Account {
        Account(
            id: accounts.nextID, name: "", balance: 0, currency: "EGP", includeInTotal: true, isCredit: false,
            balanceKnown: true, type: "BANK")
    }
    mutating func detach(_ id: Int, into target: Int?) {
        guard let old = account(id) else { return }
        if let i = accounts.firstIndex(where: { $0.id == target }), old.balanceKnown != false,
            accounts[i].balanceKnown == false || (old.balanceAt ?? 0) > (accounts[i].balanceAt ?? 0)
        {
            accounts[i].balance = old.balance
            accounts[i].balanceAt = old.balanceAt
            accounts[i].balanceKnown = true
        }
        for i in transactions.indices where transactions[i].accountId == id { transactions[i].accountId = target }
        for k in Array(prefs.autoAccounts.keys) where prefs.autoAccounts[k] == id { prefs.autoAccounts[k] = target }
        accounts.removeAll { $0.id == id }
    }
}
struct Accounts: View {
    @EnvironmentObject var store: Store
    @State var editor: Account?
    @State var moving = false
    @AppStorage("displayCode") var code = "AUTO"
    var body: some View {
        let db = store.db
        CanvasPage {
            HStack {
                Text(L("الحسابات", "Accounts")).font(.title.bold())
                Spacer()
                Button {
                    store.path.append(.settings)
                } label: {
                    Image(systemName: "gearshape").iconStyle()
                }
                Button {
                    editor = db.blankAccount
                } label: {
                    Label(L("حساب جديد", "Add"), systemImage: "plus").font(.subheadline.bold())
                }.buttonStyle(.borderedProminent)
            }
            BalanceHero(code: $code)
            if let a = db.visibleAccounts.first(where: { $0.balanceKnown == false }) {
                Button {
                    editor = a
                } label: {
                    ToolRow(title: L("أكد الرصيد", "Confirm balance"), subtitle: a.name, icon: "pencil", color: .orange)
                        .card()
                }.buttonStyle(.plain)
            }
            if db.visibleAccounts.count > 1 {
                Button {
                    moving = true
                } label: {
                    ToolRow(
                        title: L("تحويل بين حساباتي", "Transfer between accounts"), subtitle: "",
                        icon: "arrow.left.arrow.right"
                    ).card()
                }.buttonStyle(.plain)
            }
            let hidden = db.accounts.filter { $0.hidden == true }
            if !hidden.isEmpty {
                DisclosureGroup(L("حسابات مخفية", "Hidden accounts") + " · " + String(hidden.count)) {
                    ForEach(hidden) { a in
                        HStack {
                            Text(a.name)
                            Spacer()
                            Button(L("استرجاع", "Restore")) { store.update { $0.setHidden(a.id, false) } }
                        }.padding(.top, 12)
                    }
                }.card()
            }
            if db.visibleAccounts.isEmpty {
                EmptyRow(
                    icon: "wallet.bifold",
                    label: L("ابدأ بحساب جديد عشان تتابع رصيده.", "Add an account to start tracking its balance.")
                ).card()
            }
            ForEach(db.institutions) { group in
                VStack(spacing: 12) { AccountGroup(group: group, selection: $editor) }.card()
            }
        }.sheet(item: $editor) { AccountOverview(initial: $0) }.sheet(isPresented: $moving) { TransferView() }
    }
}
struct AccountEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var account: Account
    @State private var amount = ""
    @State private var target: Int?
    @State private var confirm = false
    @State private var negative = false
    var existing: Bool { store.db.account(account.id) != nil }
    var body: some View {
        NavigationStack {
            Form {
                if !existing {
                    Section(L("حسابات جاهزة", "Presets")) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(
                                    [
                                        L("جيبي", "Cash"), "InstaPay", "VF-Cash", "NBE", "CIB", "Banque Misr", "QNB",
                                        "Apple Pay", "Visa",
                                        "Mastercard", "Meeza", "Google Pay", "PayPal", "Wise", "Payoneer", "Binance",
                                        "Trust Wallet", "RedotPay", "Kast", "Orange Cash", "e& Cash", "WE Pay", "Fawry",
                                    ], id: \.self
                                ) { name in
                                    Button(name) { preset(name) }.buttonStyle(.bordered)
                                }
                            }
                        }
                    }
                }
                Section {
                    TextField(L("اسم الحساب", "Account name"), text: $account.name)
                    Picker(
                        L("النوع", "Type"),
                        selection: Binding(get: { account.type ?? "BANK" }, set: { account.type = $0 })
                    ) {
                        ForEach(["BANK", "CARD", "WALLET", "CASH", "CRYPTO"], id: \.self) { key in
                            Text(
                                arabic
                                    ? [
                                        "BANK": "بنك", "CARD": "كارت", "WALLET": "محفظة", "CASH": "كاش",
                                        "CRYPTO": "كريبتو",
                                    ][key] ?? key : key.capitalized
                            ).tag(key)
                        }
                    }
                    Picker(L("العملة", "Currency"), selection: $account.currency) {
                        ForEach(Array(Set(currencies + [account.currency])).sorted(), id: \.self) { Text($0) }
                    }.disabled(existing)
                    AmountField(label: L("الرصيد", "Balance"), value: $amount)
                    Toggle(L("رصيد سالب", "Negative balance"), isOn: $negative)
                    Toggle(
                        L("رصيد مؤكد", "Confirmed balance"),
                        isOn: Binding(get: { account.balanceKnown != false }, set: { account.balanceKnown = $0 }))
                    Toggle(
                        L("كارت ائتمان", "Credit card"),
                        isOn: Binding(get: { account.isCredit == true }, set: { account.isCredit = $0 }))
                    if account.isCredit != true {
                        Toggle(
                            L("في إجمالي فلوسك", "Include in total"),
                            isOn: Binding(
                                get: { account.includeInTotal != false }, set: { account.includeInTotal = $0 }))
                    }
                }
                if existing {
                    Button(L("إخفاء الحساب وعملياته", "Hide account and activity")) {
                        if store.update({ $0.setHidden(account.id, true) }) {
                            store.filter = TxnFilter()
                            dismiss()
                        }
                    }
                    Button(L("عرض العمليات", "View transactions")) {
                        dismiss()
                        store.choose(account: account.id)
                    }
                    Section {
                        Picker(L("دمج في", "Merge into"), selection: $target) {
                            Text(L("اختار حساب", "Select account")).tag(Int?.none)
                            ForEach(
                                store.db.visibleAccounts.filter {
                                    $0.id != account.id && $0.currency == account.currency
                                }
                            ) { a in Text(a.name).tag(Optional(a.id)) }
                        }
                        Button(
                            target == nil ? L("حذف الحساب", "Delete account") : L("دمج", "Merge"), role: .destructive
                        ) { confirm = true }
                    } footer: {
                        Text(
                            L(
                                "العمليات هتفضل موجودة. الدمج بيحتفظ بأحدث رصيد مؤكد من غير جمع الرصيدين.",
                                "Transactions are kept. Merging uses the latest confirmed balance."))
                    }
                }
            }.navigationTitle(existing ? L("تعديل الحساب", "Edit account") : L("حساب جديد", "New account"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { EditBar(enabled: !account.name.clean.isEmpty && decimal(amount) != nil) { save() } }
                .confirmationDialog(L("متأكد؟", "Are you sure?"), isPresented: $confirm, titleVisibility: .visible) {
                    Button(L("تأكيد", "Confirm"), role: .destructive) {
                        if store.update({ $0.detach(account.id, into: target) }) { dismiss() }
                    }
                }
        }.onAppear {
            amount = abs(account.balance).raw
            negative = account.balance < 0
        }
    }
    func preset(_ name: String) {
        if name == L("جيبي", "Cash") {
            account.name = name
            account.type = "CASH"
            account.currency = "EGP"
            account.agentId = "manual"
            account.includeInTotal = true
            return
        }
        account.name = name
        account.agentId = sources.first { $0.value == name }?.key
        let crypto = ["Binance", "Trust Wallet"].contains(name)
        let usd = ["PayPal", "Wise", "Payoneer", "RedotPay", "Kast"].contains(name)
        account.type =
            crypto
            ? "CRYPTO"
            : ["Visa", "Mastercard", "Meeza", "Apple Pay", "Google Pay", "RedotPay", "Kast"].contains(name)
                ? "CARD" : ["CIB", "NBE", "Banque Misr", "QNB", "InstaPay"].contains(name) ? "BANK" : "WALLET"
        account.currency = crypto ? "USDT" : usd ? "USD" : "EGP"
        account.includeInTotal = !["InstaPay", "Apple Pay", "Google Pay"].contains(name)
    }
    func save() -> Bool {
        guard let value = decimal(amount) else { return false }
        let old = store.db.account(account.id)
        account.balance = negative ? -abs(value) : value
        if old?.balance != account.balance || old?.balanceKnown != account.balanceKnown {
            account.balanceAt = Date.now.ms
        }
        if old == nil { account.balanceAt = nil }
        account.updatedAt = Date.now.ms
        return store.update { v in
            if let i = v.accounts.firstIndex(where: { $0.id == account.id }) {
                v.accounts[i] = account
            } else {
                account.id = v.accounts.nextID
                v.accounts.append(account)
            }
        }
    }
}
struct TransferView: View {
    @EnvironmentObject var store: Store
    @State var from: Int?
    @State var to: Int?
    @State var amount = ""
    @State var received = ""
    var cross: Bool { store.db.account(from)?.currency != store.db.account(to)?.currency }
    var body: some View {
        NavigationStack {
            Form {
                accountPicker(L("من", "From"), $from, store.db.visibleAccounts)
                accountPicker(L("إلى", "To"), $to, store.db.visibleAccounts)
                AmountField(label: L("المبلغ", "Amount"), value: $amount)
                if cross { AmountField(label: L("المبلغ المستلم", "Amount received"), value: $received) }
            }.navigationTitle(T(transfer)).toolbar {
                EditBar(
                    enabled: from != nil && to != nil && from != to && (decimal(amount) ?? 0) > 0
                        && (!cross || (decimal(received) ?? 0) > 0)
                ) {
                    store.update { v in
                        for id in [from, to] {
                            guard let a = v.account(id) else { continue }
                            var e = v.draft(id == from ? .expense : .income)
                            e.accountId = id
                            e.currency = a.currency
                            e.amount = decimal(id == to && cross ? received : amount) ?? 0
                            e.category = transfer
                            e.excluded = true
                            v.save(e)
                        }
                    }
                }
            }
        }
    }
}
func accountPicker(_ label: String, _ selection: Binding<Int?>, _ accounts: [Account]) -> some View {
    Picker(label, selection: selection) {
        Text(L("من غير حساب", "No account")).tag(Int?.none)
        ForEach(accounts) { a in Text(a.name + " · " + a.currency).tag(Optional(a.id)) }
    }
}
struct EntryEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var entry: Entry
    var alert: Insight?
    var fresh = false
    @State private var startedAsNew = false
    @State private var amount = ""
    @State private var deletion: Entry?
    @State private var choose = false
    @State private var remember = false
    @State private var useBalance = false
    @State private var checked = false
    @State private var initial = true
    @State private var rule = false
    @State private var addAccount = false
    @State private var priorIDs = Set<Int>()
    @State private var unit = ""
    var existing: Entry? {
        (fresh || startedAsNew || alert != nil) ? nil : store.db.transactions.first { $0.id == entry.id }
    }
    var valid: Bool {
        (decimal(amount) ?? 0) > 0 && (!choose || checked)
            && (alert == nil
                || (entry.accountId != nil && store.db.account(entry.accountId)?.currency == entry.currency))
    }
    var body: some View {
        NavigationStack {
            Form {
                if let text = entry.rawText {
                    Section(L("النص الأصلي", "Original text")) {
                        Text(text).font(.footnote).textSelection(.enabled)
                        Button(L("قاعدة من الرسالة", "Make a rule from message")) { rule = true }
                            .sheet(isPresented: $rule) {
                                RuleEditor(
                                    rule: UserRule(
                                        k: text.replacingOccurrences(
                                            of: "[0-9٠-٩]+", with: "#", options: .regularExpression),
                                        c: entry.category ?? "أخرى", p: entry.group, d: entry.direction.rawValue))
                            }
                        if alert != nil, store.db.possibleDuplicate(entry) != nil {
                            Text(
                                L(
                                    "في عملية شبهها. الحفظ هيسجل مبلغ إضافي.",
                                    "Possible duplicate. Saving will record another transaction.")
                            ).foregroundStyle(.orange)
                        }
                    }
                }
                Section {
                    Picker(L("النوع", "Type"), selection: $entry.direction) {
                        ForEach(Direction.allCases, id: \.self) { d in Text(d.name).tag(d) }
                    }.pickerStyle(.segmented).onChange(of: entry.direction) { _, d in
                        entry.category = d == .income ? "دخل" : "أخرى"
                        entry.reimbursable = false
                    }
                    if choose { Toggle(L("راجعت اتجاه العملية", "I verified the direction"), isOn: $checked) }
                    accountPicker(
                        entry.direction == .expense
                            ? L("دفعت من أنهي حساب؟", "Paid from") : L("وصلت على أنهي حساب؟", "Received into"),
                        $entry.accountId,
                        store.db.visibleAccounts.filter { alert == nil || $0.currency == entry.currency }
                    )
                    .onChange(of: entry.accountId) { _, id in
                        if let a = store.db.account(id) { entry.currency = a.currency }
                    }
                    Button(L("إضافة حساب جديد", "Add a new account")) {
                        priorIDs = Set(store.db.accounts.map(\.id))
                        addAccount = true
                    }.font(.footnote)
                        .sheet(
                            isPresented: $addAccount,
                            onDismiss: {
                                if let new = store.db.visibleAccounts.first(where: { !priorIDs.contains($0.id) }),
                                    alert == nil || entry.currency == new.currency
                                {
                                    entry.accountId = new.id
                                }
                            }
                        ) { AccountEditor(account: store.db.blankAccount) }
                    AmountField(label: L("المبلغ الإجمالي", "Total amount"), value: $amount).font(.title3.bold())
                    if entry.accountId == nil {
                        Picker(L("العملة", "Currency"), selection: $entry.currency) {
                            ForEach(currencies, id: \.self) { Text($0) }
                        }
                    }
                    if let balance = entry.balanceAfter, alert != nil {
                        Toggle(
                            L("اعتماد الرصيد", "Use reported balance") + " · " + number(balance, entry.currency),
                            isOn: $useBalance)
                    }
                    DatePicker(
                        L("التاريخ", "Date"), selection: Binding(get: { entry.date }, set: { entry.timestamp = $0.ms })
                    ).disabled(alert != nil)
                }
                details
                if entry.linkedIDs == nil {
                    if let previous = existing,
                        previous.booked == false
                            || (store.db.account(previous.accountId)?.balanceAt ?? 0) >= previous.timestamp
                    {
                        Text(
                            L(
                                "الرصيد المستورد منفصل. تعديل العملية هيغيّر التقارير فقط.",
                                "This entry uses a reported balance. Edits affect reports only.")
                        ).font(.caption)
                    }
                }
                if let existing {
                    Button(existing.deleteTitle, role: .destructive) { deletion = existing }
                }
            }.navigationTitle(L("العملية", "Transaction")).navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    EditBar(enabled: valid && entry.linkedIDs == nil) { save() }
                    if let existing, existing.company {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(existing.deleteTitle, systemImage: "trash", role: .destructive) {
                                deletion = existing
                            }
                            .tint(.red)
                            .accessibilityIdentifier("company.editor.delete")
                        }
                    }
                }
                .confirmEntryDeletion($deletion) { dismiss() }
        }.onAppear {
            guard initial else { return }
            initial = false
            startedAsNew = existing == nil
            amount = entry.amount > 0 ? entry.amount.raw : ""
            if let alert { choose = Capture(alert.body).direction == nil }
        }
    }
    var details: some View {
        Section {
            TextField(
                L("الوصف أو التاجر", "Description or merchant"),
                text: Binding(get: { entry.merchant ?? "" }, set: { entry.merchant = $0 }))
            TextField(
                L("ملاحظة", "Note"), text: Binding(get: { entry.note ?? "" }, set: { entry.note = $0 }), axis: .vertical
            )
            Picker(
                L("التصنيف", "Category"),
                selection: Binding(
                    get: { entry.category ?? "أخرى" },
                    set: { c in
                        entry.category = c
                        entry.purpose =
                            store.db.prefs.taxonomy.purposes[c] ?? android.rules.first { $0.category == c }?.purpose
                            ?? entry.purpose
                    })
            ) { ForEach(store.db.allCategories, id: \.self) { Text(T($0)).tag($0) } }
            Picker(L("الغرض", "Purpose"), selection: Binding(get: { entry.group }, set: { entry.purpose = $0 })) {
                ForEach(purposes, id: \.self) { Text(purposeName($0)).tag($0) }
            }
            if entry.merchant?.clean.isEmpty == false {
                Toggle(L("استخدم التصنيف لنفس الاسم", "Remember for this merchant"), isOn: $remember)
            }
            Toggle(
                L("استبعاد من التقارير", "Exclude from reports"),
                isOn: Binding(get: { entry.excluded == true }, set: { entry.excluded = $0 }))
            if entry.direction == .expense {
                Toggle(
                    L("مصروف شركة", "Company expense"),
                    isOn: Binding(get: { entry.company }, set: { entry.reimbursable = $0 }))
                if entry.company {
                    Stepper(
                        L("الكمية", "Quantity") + " · \(entry.quantity ?? 1)",
                        value: Binding(
                            get: { entry.quantity ?? 1 },
                            set: { q in
                                if let total = decimal(amount) {
                                    amount = (total / Decimal(entry.quantity ?? 1) * Decimal(q)).rounded().raw
                                }
                                entry.quantity = q
                            }), in: 1...99999)
                    AmountField(label: L("تغيير سعر الوحدة", "Set unit price"), value: $unit)
                        .onChange(of: unit) { _, val in
                            if let n = decimal(val), n > 0 { amount = (n * Decimal(entry.quantity ?? 1)).rounded().raw }
                        }
                    if let total = decimal(amount) {
                        LabeledContent(L("سعر الوحدة", "Unit price")) {
                            Money(total / Decimal(entry.quantity ?? 1), entry.currency)
                        }
                    }
                    Toggle(
                        L("استلمت الفلوس", "Reimbursed"),
                        isOn: Binding(
                            get: { entry.reimbursedAt != nil }, set: { entry.reimbursedAt = $0 ? Date.now.ms : nil }))
                }
            }
            if alert != nil {
                let matches = store.db.matchingRequests(entry)
                if !matches.isEmpty {
                    Picker(L("تسوية طلب", "Settle request"), selection: $entry.requestID) {
                        Text(L("بدون", "None")).tag(Int?.none)
                        ForEach(matches) { i in Text(i.body).tag(Optional(i.id)) }
                    }
                }
            }
        }
    }
    func save() -> Bool {
        guard let total = decimal(amount), total > 0 else { return false }
        let old = existing
        if alert == nil && old == nil { entry.source = "MANUAL" }
        if old == nil { entry.id = store.db.transactions.nextID }
        if let old {
            entry.affectsBalance = old.booked
            if old.amount != total { entry.amountEdited = true }
        }
        entry.amount = total
        if !entry.company {
            entry.reimbursable = false
            entry.reimbursedAt = nil
        }
        if old == nil && entry.group == "OTHER" && (entry.category == "أخرى" || entry.category == "دخل") {
            store.db.classify(&entry)
        }
        if [transfer, refund, advance, returned, used].contains(entry.category ?? "") { entry.excluded = true }
        return store.update { db in
            if let alert {
                if !db.matchingRequests(entry).contains(where: { $0.id == entry.requestID }) { entry.requestID = nil }
                db.book(entry, insight: alert.id, useBalance: useBalance)
            } else {
                db.save(entry)
            }
            if remember, let name = entry.merchant {
                db.prefs.taxonomy.rules.insert(
                    UserRule(
                        k: name, c: entry.category ?? "أخرى", p: entry.group, d: entry.direction.rawValue, m: false),
                    at: 0)
            }
        }
    }
}

extension Entry {
    fileprivate var deleteTitle: String {
        company ? L("حذف المصروف", "Delete expense") : L("حذف العملية", "Delete transaction")
    }
}

private struct EntryDeletion: ViewModifier {
    @EnvironmentObject var store: Store
    @AppStorage("hideBalances") var hidden = false
    @Binding var target: Entry?
    let onSuccess: () -> Void

    func body(content: Content) -> some View {
        content.alert(
            target?.deleteTitle ?? "",
            isPresented: Binding(get: { target != nil }, set: { if !$0 { target = nil } }),
            presenting: target
        ) { item in
            Button(L("حذف", "Delete"), role: .destructive) {
                if store.update({ $0.remove(item.id) }) { onSuccess() }
            }
            Button(L("إلغاء", "Cancel"), role: .cancel) {}
        } message: { item in
            Text(verbatim: message(item))
        }
    }

    func message(_ item: Entry) -> String {
        var lines = [item.label + (hidden ? "" : " · " + number(item.amount, item.currency))]
        if item.company && item.reimbursedAt != nil {
            lines.append(L("حذف المصروف مش هيلغي الاسترداد المسجّل.", "The recorded reimbursement will remain."))
        }
        if item.invoiceNo?.isEmpty == false {
            lines.append(L("الفواتير المحفوظة هتفضل زي ما هي.", "Saved invoices will stay unchanged."))
        }
        return lines.joined(separator: "\n")
    }
}

extension View {
    func confirmEntryDeletion(_ target: Binding<Entry?>, onSuccess: @escaping () -> Void = {}) -> some View {
        modifier(EntryDeletion(target: target, onSuccess: onSuccess))
    }
}

struct AccountGroup: View {
    let group: Institution
    @Binding var selection: Account?
    var compact = false
    var header: some View {
        HStack {
            Text(group.name).font(.headline)
            Text("(\(group.accounts.count))").font(.caption).foregroundStyle(.secondary)
            Spacer()
            if group.counted > 0 { DisplayMoney(group.total).font(.subheadline.bold()) }
        }
    }
    var rows: some View {
        ForEach(group.accounts) { a in
            Button {
                selection = a
            } label: {
                AccountRow(account: a)
            }
            .buttonStyle(.plain).accessibilityIdentifier("account.open.\(a.id)")
        }
    }
    var body: some View {
        if group.accounts.count > 1 && compact {
            DisclosureGroup {
                VStack(spacing: 12) { rows }.padding(.top, 12)
            } label: {
                header
            }
        } else {
            if group.accounts.count > 1 { header }
            rows
        }
    }
}

struct AccountOverview: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let initial: Account
    @State private var editing = false
    @State private var entry: Entry?
    @State private var monthly = true
    var body: some View {
        if initial.name.isEmpty || initial.balanceKnown == false {
            AccountEditor(account: initial)
        } else {
            NavigationStack {
                if let a = store.db.account(initial.id) {
                    let entries = store.db.visibleEntries.filter {
                        $0.accountId == a.id && (!monthly || $0.date.month == Date.now.month)
                    }.sorted { $0.timestamp > $1.timestamp }
                    List {
                        Section {
                            DisplayMoney(a.balance, a.currency).font(.title.bold())
                            Text(a.exclusion(store.db.prefs) ?? L("داخل إجمالي فلوسك", "Included in total"))
                                .font(.footnote).foregroundStyle(.secondary)
                            if let id = a.agentId, let source = sourceName(id) {
                                LabeledContent(L("المصدر", "Source"), value: source)
                            }
                            if let at = a.balanceAt, at > 0 {
                                LabeledContent(
                                    L("آخر تأكيد للرصيد", "Balance confirmed"),
                                    value: dateOf(at).geebakDate(date: .abbreviated, time: .shortened))
                            }
                        }
                        Section(L("حركة الحساب", "Account activity")) {
                            Picker(L("الفترة", "Period"), selection: $monthly) {
                                Text(L("الشهر ده", "This month")).tag(true)
                                Text(L("كل الفترات", "All time")).tag(false)
                            }.pickerStyle(.segmented)
                            FlowSummary(entries: entries, allActivity: true, emptyCurrency: a.currency).listRowInsets(
                                EdgeInsets())
                            Text(L("تشمل التحويلات ومصاريف الشركة", "Includes transfers and company expenses")).font(
                                .caption
                            ).foregroundStyle(.secondary)
                            ForEach(entries) { e in
                                Button {
                                    entry = e
                                } label: {
                                    EntryRow(entry: e, showEquivalent: true)
                                }.buttonStyle(.plain)
                            }
                            if entries.isEmpty { Text(L("مفيش عمليات في الفترة دي", "No activity in this period")) }
                        }
                    }.navigationTitle(a.name).navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) { Button(L("تم", "Done")) { dismiss() } }
                            ToolbarItem(placement: .confirmationAction) {
                                Button(L("تعديل", "Edit")) { editing = true }
                            }
                        }
                        .sheet(
                            isPresented: $editing,
                            onDismiss: {
                                if !store.db.visibleAccounts.contains(where: { $0.id == initial.id }) { dismiss() }
                            }
                        ) { AccountEditor(account: a) }
                        .sheet(item: $entry) { EntryEditor(entry: $0) }
                } else {
                    Color.clear.onAppear { dismiss() }
                }
            }
        }
    }
}
