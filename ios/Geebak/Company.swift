import SwiftUI

struct CompanyView: View {
    @EnvironmentObject var store: Store
    @State var selected = Set<Int>()
    @State var code = "EGP"
    @State var editor: Entry?
    @State private var deletion: Entry?
    @State var sheet: Action?
    enum Action: String, Identifiable {
        case refund, invoice, advance, returned
        var id: String { rawValue }
    }
    var db: Ledger { store.db }
    var items: [Entry] {
        db.visibleEntries.filter { $0.company && $0.currency == code }.sorted { $0.timestamp > $1.timestamp }
    }
    var pending: [Entry] { items.filter { $0.reimbursedAt == nil } }
    var chosen: [Entry] { selected.isEmpty ? pending : items.filter { selected.contains($0.id) } }
    var body: some View {
        CanvasPage {
            HStack {
                Picker(L("العملة", "Currency"), selection: $code) {
                    ForEach(Array(Set(currencies + db.visibleEntries.map(\.currency))).sorted(), id: \.self) {
                        Text($0)
                    }
                }
                .onChange(of: code) { _, _ in selected = [] }
                Spacer()
                Button {
                    editor = db.draft(company: true)
                    editor?.currency = code
                    if db.account(editor?.accountId)?.currency != code { editor?.accountId = nil }
                } label: {
                    Label(L("مصروف جديد", "New expense"), systemImage: "plus")
                }.buttonStyle(.borderedProminent)
            }
            VStack(alignment: .leading, spacing: 13) {
                Text(L("الشركة مديونالك بـ", "Company owes you")).font(.subheadline)
                Money(pending.reduce(0) { $0 + $1.amount }, code).font(.largeTitle.bold())
                HStack {
                    Text(L("مستحق · \(pending.count)", "Outstanding · \(pending.count)"))
                    Spacer()
                    Text(L("استلمت", "Received"))
                    Money(items.filter { $0.reimbursedAt != nil }.reduce(0) { $0 + $1.amount }, code)
                }.font(.footnote)
                if !selected.isEmpty {
                    HStack {
                        Text(L("المحدد", "Selected"))
                        Money(chosen.reduce(0) { $0 + $1.amount }, code)
                    }.bold()
                }
                Button {
                    sheet = .refund
                } label: {
                    Label(L("استلمت الفلوس", "Settle expenses"), systemImage: "checkmark.circle").frame(
                        maxWidth: .infinity)
                }
                .actionStyle().disabled(chosen.isEmpty || chosen.contains { $0.reimbursedAt != nil })
                Button {
                    sheet = .invoice
                } label: {
                    Label(L("فاتورة وطباعة وExcel", "Invoice, print & Excel"), systemImage: "printer.fill")
                        .font(.subheadline.bold()).foregroundStyle(Color.black).frame(
                            maxWidth: .infinity, minHeight: 46
                        ).background(.white, in: RoundedRectangle(cornerRadius: 15))
                }.disabled(items.isEmpty).accessibilityIdentifier("company.invoice")
            }.hero()
            CompanyMatches(code: code, pending: pending)
            NavigationLink(value: Page.invoices) {
                ToolRow(
                    title: L("الفواتير المحفوظة", "Saved invoices"), subtitle: "\(db.invoices.count)",
                    icon: "doc.text.fill", color: .blue
                ).card()
            }.buttonStyle(.plain)
            LabeledContent(L("الصافي بعد العهدة", "Net after company funds")) {
                Money(pending.reduce(0) { $0 + $1.amount } - db.custody(code), code)
            }.card()
            DisclosureGroup {
                HStack {
                    Button(T(advance)) { sheet = .advance }
                    Spacer()
                    Button(T(returned)) { sheet = .returned }.disabled(db.custody(code) <= 0)
                }.padding(.top)
            } label: {
                HStack {
                    Text(L("عهدة الشركة", "Company funds"))
                    Spacer()
                    Money(db.custody(code), code)
                }
            }.card()
            if items.isEmpty {
                EmptyRow(
                    icon: "briefcase", label: L("سجّل اللي دفعته من جيبك للشغل.", "Record expenses you paid for work.")
                ).card()
            }
            ForEach([false, true], id: \.self) { paid in
                let list = items.filter { ($0.reimbursedAt != nil) == paid }
                if !list.isEmpty {
                    SectionTitle(title: paid ? L("استلمتها", "Reimbursed") : L("لسه مستحقة", "Outstanding")) {
                        Button(L("تحديد الكل", "Select all")) { selected = Set(list.map(\.id)) }
                    }
                    ForEach(list) { e in
                        HStack {
                            Button {
                                if !selected.insert(e.id).inserted { selected.remove(e.id) }
                            } label: {
                                Image(systemName: selected.contains(e.id) ? "checkmark.square.fill" : "square").font(
                                    .title3
                                ).frame(width: 35, height: 44)
                            }
                            Button {
                                editor = e
                            } label: {
                                EntryRow(entry: e, account: db.account(e.accountId))
                            }.buttonStyle(.plain)
                            Button(role: .destructive) {
                                deletion = e
                            } label: {
                                Image(systemName: "trash")
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(.red)
                                    .frame(width: 36, height: 36)
                                    .background(.red.opacity(0.09), in: Circle())
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L("حذف المصروف", "Delete expense") + " " + e.label)
                            .accessibilityIdentifier("company.delete.\(e.id)")
                        }.card(12)
                    }
                }
            }
        }.navigationTitle(L("مصاريف الشركة", "Company expenses"))
            .toolbar { if !selected.isEmpty { Button(L("إلغاء", "Clear")) { selected = [] } } }
            .confirmEntryDeletion($deletion)
            .onChange(of: items.map(\.id)) { _, ids in selected.formIntersection(ids) }
            .sheet(item: $editor) { item in
                EntryEditor(entry: item, fresh: !db.transactions.contains { $0.id == item.id })
            }
            .sheet(item: $sheet, onDismiss: { selected = [] }) { action in
                CompanyAction(
                    mode: action, candidates: action == .invoice ? items : chosen, code: code, selection: selected,
                    scope: selected.isEmpty && !pending.isEmpty ? .outstanding : (selected.isEmpty ? .all : .selected))
            }
    }
}
struct CompanyAction: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let mode: CompanyView.Action
    let candidates: [Entry]
    let code: String
    let selection: Set<Int>
    @State var scope: InvoiceScope
    var items: [Entry] {
        mode == .invoice ? scope.entries(candidates, selection: selection) : candidates
    }
    @State var account: Int?
    @State var method = 0
    @State var amount = ""
    @State var company = ""
    @State var employee = ""
    @State var created: Invoice?
    var sum: Decimal { items.reduce(0) { $0 + $1.amount } }
    var ids: Set<Int> { store.db.settleIDs(items, limit: decimal(amount) ?? 0) }
    var selected: Decimal {
        let set = ids
        return items.filter { set.contains($0.id) }.reduce(0) { $0 + $1.amount }
    }
    var valid: Bool {
        if mode == .invoice { return !items.isEmpty && sum > 0 }
        guard let total = decimal(amount), total > 0 else { return false }
        if mode == .refund {
            if total != selected { return false }
            if method == 2 { return total <= store.db.custody(code) }
            if method == 0 { return true }
        }
        return account != nil && (mode != .returned || total <= store.db.custody(code))
    }
    var body: some View {
        NavigationStack {
            if let created {
                InvoiceDetail(invoice: created).toolbar { Button(L("تم", "Done")) { dismiss() } }
            } else {
                Form {
                    if mode == .invoice {
                        Picker(L("بنود الفاتورة", "Invoice items"), selection: $scope) {
                            ForEach(InvoiceScope.allCases, id: \.self) { option in
                                if option != .selected || !selection.isEmpty {
                                    Text(
                                        option.name + " ("
                                            + String(option.entries(candidates, selection: selection).count) + ")"
                                    ).tag(option)
                                }
                            }
                        }.pickerStyle(.inline)
                        TextField(L("الشركة", "Company"), text: $company)
                        TextField(L("الموظف", "Employee"), text: $employee)
                        Money(sum, code).font(.title2.bold())
                    } else {
                        AmountField(label: L("المبلغ", "Amount") + " · " + code, value: $amount)
                        if mode == .refund {
                            Picker(L("طريقة التسوية", "Settlement"), selection: $method) {
                                Text(L("المبلغ مسجّل بالفعل", "Already recorded")).tag(0)
                                Text(L("إضافة الرصيد", "Credit account")).tag(1)
                                Text(T(used)).tag(2)
                            }
                            Text(L("المطابق للمصاريف", "Matched expenses") + " · " + number(selected, code))
                            if selected != decimal(amount) {
                                Text(
                                    L(
                                        "اكتب مبلغ يساوي مجموع البنود بالكامل.",
                                        "Enter the exact total of the matched items.")
                                ).foregroundStyle(.orange)
                            }
                        }
                        if mode != .refund || method == 1 {
                            accountPicker(
                                L("الحساب", "Account"), $account,
                                store.db.visibleAccounts.filter { $0.currency == code })
                        }
                    }
                    let picked = mode == .refund ? ids : Set<Int>()
                    ForEach(items.filter { mode == .invoice || picked.contains($0.id) }) { e in EntryRow(entry: e) }
                }.navigationTitle(
                    mode == .invoice ? L("إصدار فاتورة", "Create invoice") : L("عهدة وتسوية", "Company settlement")
                )
                .navigationBarTitleDisplayMode(.inline).toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(L("إلغاء", "Cancel")) { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(L("تأكيد", "Confirm")) { confirm() }.disabled(!valid)
                    }
                }
            }
        }.onAppear {
            amount = sum.raw
            company = store.db.prefs.company
            employee = store.db.prefs.employee
        }
    }
    func confirm() {
        if mode == .invoice {
            var db = store.db
            do {
                let invoice = try db.createInvoice(
                    items, company: company.clean, employee: employee.clean, scope: scope)
                if store.replace(db) { created = invoice }
            } catch { store.error = error.localizedDescription }
            return
        }
        let picked = ids
        if store.update({ v in
            if mode == .refund {
                for i in v.transactions.indices where picked.contains(v.transactions[i].id) {
                    v.transactions[i].reimbursedAt = Date.now.ms
                }
                if method == 0 { return }
            }
            var e = v.draft(mode == .returned || method == 2 ? .expense : .income)
            e.accountId = method == 2 ? nil : account
            e.currency = code
            e.amount = decimal(amount) ?? 0
            e.category = mode == .advance ? advance : mode == .returned ? returned : method == 2 ? used : refund
            e.excluded = true
            e.purpose = "WORK"
            if mode == .refund { e.linkedIDs = Array(picked) }
            v.save(e)
        }) {
            dismiss()
        }
    }
}
struct Invoices: View {
    @EnvironmentObject var store: Store
    @State var query = ""
    var body: some View {
        List(
            store.db.invoices.reversed().filter {
                query.isEmpty || ($0.number + $0.company + $0.employee).localizedStandardContains(query)
            }
        ) { i in
            NavigationLink {
                InvoiceDetail(invoice: i)
            } label: {
                VStack(alignment: .leading) {
                    Text(i.number).bold()
                    Text(i.company)
                    Money(i.total, i.code)
                }
            }
        }.searchable(text: $query).navigationTitle(L("الفواتير", "Invoices"))
    }
}
struct InvoiceDetail: View {
    let invoice: Invoice
    @State private var file: SharedFile?
    @State private var failed = false
    var body: some View {
        List {
            Section(invoice.number) {
                let parties = [invoice.company, invoice.employee].filter { !$0.isEmpty }
                if !parties.isEmpty { Text(parties.joined(separator: " · ")) }
                LabeledContent(
                    L("تاريخ الإصدار", "Issued"),
                    value: dateOf(invoice.createdAt).geebakDate(date: .abbreviated, time: .shortened))
                let scope = InvoiceScope(rawValue: invoice.scope)?.name ?? L("مصاريف الشركة", "Company expenses")
                LabeledContent(scope, value: String(invoice.itemCount))
                Money(invoice.total, invoice.code).font(.title.bold())
                HStack {
                    Button("PDF") { export("pdf") }
                    Spacer()
                    Button("Excel") { export("xlsx") }
                    Spacer()
                    Button(L("طباعة", "Print")) { export("pdf", printNow: true) }
                }.buttonStyle(.borderless)
            }
            let lines = invoice.lines
            ForEach(lines.indices, id: \.self) { i in
                let line = lines[i]
                VStack(alignment: .leading, spacing: 5) {
                    LabeledContent(line.title) { Money(line.total, line.currency).bold() }
                    HStack {
                        Text(dateOf(line.ts).geebakDate(date: .numeric, time: .omitted))
                        Text(T(line.category))
                        Spacer()
                        Text(line.reimbursed ? L("اتردّ", "Reimbursed") : L("مستحق", "Outstanding"))
                    }.font(.caption).foregroundStyle(.secondary)
                    if line.qty > 1 {
                        HStack {
                            Text("\(line.qty) ×")
                            Money(line.unit, line.currency)
                        }.font(.caption)
                    }
                    if let note = line.note, !note.isEmpty { Text(note).font(.footnote) }
                }
            }
        }.navigationTitle(L("فاتورة", "Invoice")).sheet(item: $file) { ShareView(url: $0.url) }
            .alert(L("تعذر التصدير", "Export failed"), isPresented: $failed) { Button("OK") {} }
    }
    func export(_ format: String, printNow: Bool = false) {
        let sub = invoice.company + " · " + invoice.employee + " · " + number(invoice.total, invoice.code)
        var rows = [
            [
                L("التاريخ", "Date"), L("الصنف", "Item"), L("الكمية", "Qty"), L("الوحدة", "Unit"),
                L("الإجمالي", "Total"), L("العملة", "Currency"), L("ملاحظات", "Notes"),
            ]
        ]
        for line in invoice.lines {
            rows.append([
                dateOf(line.ts).geebakDate(date: .numeric, time: .omitted), line.title, String(line.qty),
                line.unit.rounded().raw, line.total.raw, line.currency, line.note ?? "",
            ])
        }
        rows.append([
            invoice.number, invoice.company, "", L("الإجمالي", "Total"), invoice.total.raw, invoice.code,
            invoice.employee,
        ])
        do {
            let result = try SharedFile.make(
                invoice.number, format, rows, numeric: [2, 3, 4], subtitle: sub, invoice: true)
            if printNow {
                let controller = UIPrintInteractionController.shared
                controller.printingItem = result.url
                controller.present(animated: true)
            } else {
                file = result
            }
        } catch { failed = true }
    }
}

struct CompanyMatches: View {
    @EnvironmentObject var store: Store
    let code: String
    let pending: [Entry]
    @State var selected: Entry?
    var matches: [Entry] {
        guard let start = pending.map(\.timestamp).min() else { return [] }
        let sum = pending.reduce(Decimal.zero) { $0 + $1.amount }
        return store.db.visibleEntries.filter {
            $0.direction == .income && $0.personal && !$0.topUp && $0.timestamp >= start && $0.currency == code
                && $0.amount <= sum && $0.category != "مرتب"
        }.sorted { $0.timestamp > $1.timestamp }
    }
    var body: some View {
        if !pending.isEmpty && !matches.isEmpty {
            DisclosureGroup {
                ForEach(matches) { e in
                    Button {
                        selected = e
                    } label: {
                        EntryRow(entry: e, account: store.db.account(e.accountId))
                    }.buttonStyle(.plain).padding(.top, 8)
                }
            } label: {
                Label(L("طابق تحويل وصل لك", "Match a received transfer"), systemImage: "arrow.triangle.2.circlepath")
                    .font(.headline)
            }.card()
                .sheet(item: $selected) { e in
                    let entries = store.db.settlements(for: e)
                    NavigationStack {
                        List {
                            EntryRow(entry: e)
                            if entries.isEmpty {
                                Text(
                                    L(
                                        "مفيش مجموعة مستحقات بنفس مبلغ التحويل.",
                                        "No outstanding expenses add up to this transfer."))
                            } else {
                                Section(L("البنود المقترحة", "Suggested expenses")) {
                                    ForEach(entries) { item in EntryRow(entry: item) }
                                }
                                Text(
                                    L(
                                        "هيتسجل التحويل كاسترداد شركة من غير ما نضيف الفلوس تاني.",
                                        "This marks the existing transfer as a reimbursement without crediting your account again."
                                    ))
                                Button(L("تأكيد التسوية", "Confirm settlement")) {
                                    if store.update({ $0.reconcile(e.id) }) { selected = nil }
                                }
                            }
                        }.navigationTitle(L("مطابقة التحويل", "Match transfer")).toolbar {
                            Button(L("إغلاق", "Close")) { selected = nil }
                        }
                    }
                }
        }
    }
}
