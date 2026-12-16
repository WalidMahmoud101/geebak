import SwiftUI

struct Inbox: View {
    @EnvironmentObject var store: Store
    var agent: String? = nil
    @State var tab = 0
    @State var review: Insight?
    @State var deleting: Insight?
    @State var input = ""
    @State var manual = false
    var body: some View {
        let list = store.db.insights.reversed().filter { i in
            if let agent, i.agentId != agent { return false }
            switch tab {
            case 1: return i.isRequest && i.waiting
            case 2: return i.resolved == true && !i.archived
            case 3: return i.archived
            default: return i.waiting
            }
        }
        List {
            Picker("", selection: $tab) {
                Text(L("الوارد", "Inbox")).tag(0)
                Text(L("طلبات", "Requests")).tag(1)
                Text(L("اتسجلت", "Booked")).tag(2)
                Text(L("المحذوفات", "Trash")).tag(3)
            }.pickerStyle(.segmented).listRowInsets(EdgeInsets())
            if tab == 0 && agent == nil {
                NavigationLink {
                    AlertReview()
                } label: {
                    Label(L("راجع الرسايل وصلّح", "Review and repair"), systemImage: "checklist")
                }
            }
            if list.isEmpty { EmptyRow(icon: "tray", label: L("مفيش تنبيهات هنا", "No alerts here")) }
            ForEach(list) { i in
                VStack(alignment: .leading, spacing: 9) {
                    Text([sourceName(i.agentId), i.displayTitle].compactMap { $0 }.joined(separator: " · ")).font(
                        .headline)
                    Text(i.displayBody).font(.subheadline).textSelection(.enabled)
                    Text(dateOf(i.timestamp), style: .date).font(.caption).foregroundStyle(.secondary)
                    if i.waiting {
                        if i.isRequest {
                            Label(
                                L(
                                    "مستني تأكيد الدفع. الرصيد ما اتغيرش.",
                                    "Awaiting payment confirmation. Balance unchanged."), systemImage: "clock"
                            ).foregroundStyle(.orange).font(.caption)
                            settlement(i)
                        } else if i.dedupKey.hasPrefix("import|") {
                            buttons(i)
                        }
                    }
                    HStack {
                        Button(i.archived ? L("استرجاع", "Restore") : L("نقل للمحذوفات", "Move to trash")) {
                            store.update { v in
                                if let j = v.insights.firstIndex(where: { $0.id == i.id }) {
                                    v.insights[j].archived.toggle()
                                }
                            }
                        }
                        if i.archived {
                            Spacer()
                            Button(L("حذف نهائي", "Delete forever"), role: .destructive) { deleting = i }
                        }
                    }.font(.footnote)
                }.buttonStyle(.borderless).padding(.vertical, 5)
            }
        }.navigationTitle(agent.flatMap(sourceName) ?? L("التنبيهات", "Alerts"))
            .toolbar {
                if agent == nil {
                    Button {
                        manual = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    NavigationLink(value: Page.agents) { Image(systemName: "cpu") }
                }
            }
            .onAppear {
                store.drain()
                store.update { db in
                    for j in db.insights.indices where agent == nil || db.insights[j].agentId == agent {
                        db.insights[j].read = true
                    }
                }
            }.refreshable { store.drain() }
            .sheet(item: $review) { i in EntryEditor(entry: store.db.review(i), alert: i) }
            .sheet(isPresented: $manual) {
                NavigationStack {
                    Form {
                        Text(
                            L(
                                "الصق رسالة واحدة مع اسم المرسل، بدون أكواد التحقق.",
                                "Paste one alert with its sender. Leave out verification codes."))
                        TextEditor(text: $input).frame(minHeight: 140)
                    }.navigationTitle(L("راجع الرسالة", "Review message")).toolbar {
                        EditBar(enabled: !input.clean.isEmpty && !Capture.sensitive(input)) {
                            let ok = store.update {
                                $0.ingest(
                                    text: String(input.clean.prefix(4000)), date: .now, id: UUID(), trusted: false)
                            }
                            if ok {
                                input = ""
                                tab = 0
                            }
                            return ok
                        }
                    }
                }
            }
            .confirmationDialog(
                L("الحذف نهائي. متأكد؟", "Delete permanently?"),
                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                titleVisibility: .visible, presenting: deleting
            ) { item in
                Button(L("حذف", "Delete"), role: .destructive) {
                    store.update { $0.insights.removeAll { $0.id == item.id } }
                }
            }
    }
    @ViewBuilder func settlement(_ request: Insight) -> some View {
        let p = Capture(request.body)
        let candidates = store.db.visibleEntries.filter {
            $0.requestID == nil && $0.amount == p.amount && $0.currency == p.currency
                && $0.timestamp >= request.timestamp && $0.personal
        }.sorted { $0.timestamp > $1.timestamp }
        if !candidates.isEmpty {
            Menu(L("ربط بعملية مسددة بالفعل", "Link an existing payment")) {
                ForEach(candidates) { item in
                    Button(
                        item.direction.name + " · " + item.label + " · "
                            + item.date.geebakDate(date: .numeric, time: .shortened)
                    ) {
                        store.update { v in
                            guard let j = v.insights.firstIndex(where: { $0.id == request.id && $0.waiting }),
                                let k = v.transactions.firstIndex(where: { $0.id == item.id && $0.requestID == nil })
                            else { return }
                            v.insights[j].resolved = true
                            v.transactions[k].requestID = request.id
                        }
                    }
                }
            }
        }
    }
    @ViewBuilder func buttons(_ i: Insight) -> some View {
        let p = Capture(i.body)
        if !p.blocked {
            if p.balance != nil && p.amount == nil && p.direction == nil {
                let eligible = store.db.visibleAccounts.filter {
                    $0.currency == p.currency && ($0.balanceAt ?? 0) < i.timestamp
                }
                if eligible.isEmpty {
                    Text(
                        L("محتاج حساب بنفس العملة من غير رصيد أحدث.", "Add a matching account without a newer balance.")
                    )
                } else {
                    Menu(L("تحديث رصيد حساب", "Apply balance to account")) {
                        ForEach(eligible) { a in Button(a.name) { store.update { $0.setBalance(i, a.id) } } }
                    }
                }
            } else {
                if store.db.possibleDuplicate(store.db.review(i)) != nil {
                    Text(L("ممكن تكون اتسجلت قبل كده", "Possible duplicate")).foregroundStyle(.orange)
                }
                Button(L("راجع العملية", "Review transaction")) { review = i }
            }
        }
    }
}

struct AgentsView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        List {
            Section(L("الاختصارات", "Shortcuts")) {
                Text(
                    L(
                        "في الاختصارات افتح الأتمتة واختار رسالة من مرسل محدد، أو إشعار من InstaPay لو متاح. مرّر نص التنبيه لإجراء «استيراد تنبيه إلى جيبك» واكتب اسم المصدر. اختار التشغيل فورًا. لو النظام مش بيمرّر النص، الصقه من علامة + في الجرس.",
                        "Create a Shortcuts automation for a message from a specific sender or an InstaPay notification if available. Pass its text to Import alert into Geebak, specify the sender and select Run Immediately. If the trigger supplies no text, paste it using + in Alerts."
                    )
                ).font(.subheadline)
                Label(L("استيراد رسالة بنك إلى جيبك", "Import bank message into Geebak"), systemImage: "message.fill")
                Label(
                    L("استيراد إشعار InstaPay إلى جيبك", "Import InstaPay notification into Geebak"),
                    systemImage: "bolt.fill")
                Link(L("افتح الاختصارات", "Open Shortcuts"), destination: URL(string: "shortcuts://")!)
                NavigationLink(L("راجع الرسايل وصلّح", "Review and repair")) { AlertReview() }
                NavigationLink(L("التنبيهات", "Alerts"), value: Page.inbox)
            }
            Section {
                ForEach(sources.keys.sorted(), id: \.self) { key in
                    DisclosureGroup {
                        toggle(key)
                        if key != "other_banks" {
                            Picker(
                                L("تسجيل تلقائي", "Auto-record"),
                                selection: Binding(
                                    get: { store.db.prefs.autoAccounts[key] },
                                    set: { id in store.update { $0.prefs.autoAccounts[key] = id } })
                            ) {
                                Text(L("مراجعة فقط", "Review only")).tag(Int?.none)
                                ForEach(store.db.visibleAccounts) { a in Text(a.name).tag(Optional(a.id)) }
                            }
                        }
                        let entries = store.db.visibleEntries.filter { $0.agentId == key }
                        if let last = entries.max(by: { $0.timestamp < $1.timestamp }) {
                            LabeledContent(
                                L("آخر عملية", "Last transaction"),
                                value: last.date.geebakDate(date: .abbreviated, time: .shortened)
                            )
                            .font(.caption)
                        }
                        let waiting = store.db.insights.filter { $0.agentId == key && $0.waiting }
                        if !waiting.isEmpty {
                            NavigationLink(L("للمراجعة", "Awaiting review") + " · " + String(waiting.count)) {
                                Inbox(agent: key)
                            }
                        }
                    } label: {
                        HStack {
                            Text(sourceName(key) ?? key)
                            Spacer()
                            let total = store.db.visibleEntries.filter { $0.agentId == key }.count
                            Text(L("العمليات", "Transactions") + " · " + String(total)).font(.caption).foregroundStyle(
                                .secondary)
                        }
                    }
                }
            } header: {
                Text(L("وكلاء الالتقاط", "Capture agents"))
            } footer: {
                Text(
                    L(
                        "اختار الحساب الحقيقي للمصدر. لو الجهاز مقفول التنبيه بيستنى فتح التطبيق. طلبات الدفع والمبالغ الملتبسة بتفضل للمراجعة.",
                        "Select the actual account for each source. Alerts received while locked wait for the app to open. Requests and ambiguous amounts stay in review."
                    ))
            }
            Section(L("وكلاء التحليل", "Insights")) {
                ForEach(["categorizer", "salary", "subscriptions", "budget", "anomaly", "balance_guard"], id: \.self) {
                    k in toggle(k)
                }
                NavigationLink(L("ميزانيات الشهر", "Monthly budgets"), value: Page.budget)
                NavigationLink(L("متابعة المرتب", "Salary tracking"), value: Page.salary)
                NavigationLink(L("التصنيفات والقواعد", "Categories & rules"), value: Page.rules)
            }
        }.navigationTitle(L("الوكلاء", "Agents"))
    }
    func toggle(_ key: String) -> some View {
        let names = [
            "categorizer": "التصنيف", "salary": "المرتب", "subscriptions": "الاشتراكات", "budget": "الميزانية",
            "anomaly": "المصاريف الكبيرة", "balance_guard": "حارس الرصيد",
        ]
        let english = [
            "categorizer": "Classification", "salary": "Salary", "subscriptions": "Subscriptions", "budget": "Budget",
            "anomaly": "Large expenses", "balance_guard": "Low balance",
        ]
        return Toggle(
            L(names[key] ?? "مفعّل", english[key] ?? "Enabled"),
            isOn: Binding(
                get: { !store.db.prefs.disabled.contains(key) },
                set: { on in
                    store.update { db in if on { db.prefs.disabled.remove(key) } else { db.prefs.disabled.insert(key) }
                    }
                }))
    }
}

struct AlertReview: View {
    @EnvironmentObject var store: Store
    @State var checked = Set<Int>()
    @State var repairs = Set<Int>()
    @State var confirm = false
    @State var editor: Insight?
    @State var summary = ""
    var body: some View {
        let db = store.db
        let waiting = db.insights.filter { $0.waiting && $0.dedupKey.hasPrefix("import|") }
        let corrections = db.repairCandidates
        List {
            Text(
                L(
                    "بنراجع النصوص اللي دخلت جيبك بالاختصارات أو اللصق. اختار التعديلات بنفسك. طلبات الدفع والمبالغ اللي عدلتها بإيدك مش هتتغير.",
                    "Review messages already imported or pasted into Geebak. Select changes to apply. Requests and manually corrected amounts stay untouched."
                )
            ).font(.footnote)
            if !summary.isEmpty { Text(summary).foregroundStyle(Color.mintInk) }
            if waiting.isEmpty && corrections.isEmpty {
                EmptyRow(icon: "checkmark.circle", label: L("مفيش تعديلات معلّقة", "Nothing to repair"))
            }
            if !corrections.isEmpty {
                Section(L("تصحيح المبالغ", "Amount corrections")) {
                    ForEach(corrections) { e in
                        Button {
                            if !repairs.insert(e.id).inserted { repairs.remove(e.id) }
                        } label: {
                            VStack(alignment: .leading) {
                                Text(e.rawText ?? "").font(.caption)
                                HStack {
                                    Image(systemName: repairs.contains(e.id) ? "checkmark.circle.fill" : "circle")
                                    Money(e.amount, e.currency)
                                    Image(systemName: "arrow.forward")
                                    Money(Capture(e.rawText ?? "").amount ?? 0, e.currency)
                                }
                            }
                        }
                    }
                }
            }
            Section(L("تنبيهات للمراجعة", "Alerts to review")) {
                ForEach(waiting) { i in
                    let p = Capture(i.body)
                    let e = db.review(i)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(i.displayBody).font(.caption)
                        if db.pendingAuto(i) {
                            Button {
                                if !checked.insert(i.id).inserted { checked.remove(i.id) }
                            } label: {
                                HStack {
                                    Image(systemName: checked.contains(i.id) ? "checkmark.circle.fill" : "circle")
                                    Text(p.heading)
                                    Spacer()
                                    Money(p.amount ?? p.balance ?? 0, p.currency)
                                }
                            }
                            Text(db.account(e.accountId)?.name ?? "").font(.caption)
                            if let balance = p.balance, p.amount != nil {
                                LabeledContent(L("الرصيد بعد العملية", "Balance after")) { Money(balance, p.currency) }
                            }
                        } else if p.blocked || p.request || (p.amount == nil && p.balance != nil) {
                            Text(L("راجع من الجرس", "Review in Alerts")).font(.caption)
                        } else {
                            Button(
                                db.possibleDuplicate(e) == nil
                                    ? L("راجع العملية والحساب", "Review transaction and account")
                                    : L("ممكن تكون مكررة. راجعها", "Possible duplicate. Review")
                            ) { editor = i }
                        }
                    }
                }
            }
        }.navigationTitle(L("راجع وصلّح", "Review & repair"))
            .toolbar { Button(L("طبّق", "Apply")) { confirm = true }.disabled(checked.isEmpty && repairs.isEmpty) }
            .sheet(item: $editor) { i in EntryEditor(entry: store.db.review(i), alert: i) }
            .confirmationDialog(
                L("حفظ نسخة وتطبيق المحدد؟", "Create a recovery copy and apply selection?"), isPresented: $confirm,
                titleVisibility: .visible
            ) {
                Button(L("تأكيد", "Confirm")) {
                    var next = store.db
                    next.applyRepairs(checked, repairs)
                    if store.restoring(next) {
                        checked = []
                        repairs = []
                        summary = L(
                            "تمت المراجعة. الحالات الملتبسة فضلت معلّقة.",
                            "Review complete. Ambiguous items remain pending.")
                    }
                }
            }
    }
}
