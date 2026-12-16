import SwiftUI

struct Inbox: View {
    @EnvironmentObject var store: Store
    @State var tab = 0
    @State var review: Insight?
    @State var deleting: Insight?
    @State var input = ""
    @State var manual = false
    var body: some View {
        let list = store.db.insights.reversed().filter { i in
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
            if list.isEmpty { EmptyRow(icon: "tray", label: L("مفيش تنبيهات هنا", "No alerts here")) }
            ForEach(list) { i in
                VStack(alignment: .leading, spacing: 9) {
                    Text((sources[i.agentId] ?? "") + " · " + i.displayTitle).font(.headline)
                    Text(i.body).font(.subheadline).textSelection(.enabled)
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
        }.navigationTitle(L("التنبيهات", "Alerts"))
            .toolbar {
                Button {
                    manual = true
                } label: {
                    Image(systemName: "plus")
                }
                NavigationLink(value: Page.agents) { Image(systemName: "cpu") }
            }
            .onAppear {
                store.drain()
                store.update { db in for j in db.insights.indices { db.insights[j].read = true } }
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
        let candidates = store.db.transactions.filter {
            $0.requestID == nil && $0.amount == p.amount && $0.currency == p.currency
                && $0.timestamp >= request.timestamp && $0.personal
        }.sorted { $0.timestamp > $1.timestamp }
        if !candidates.isEmpty {
            Menu(L("ربط بعملية مسددة بالفعل", "Link an existing payment")) {
                ForEach(candidates) { item in
                    Button(
                        item.direction.name + " · " + item.label + " · "
                            + item.date.formatted(date: .numeric, time: .shortened)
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
                let eligible = store.db.accounts.filter {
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
                Link(L("افتح الاختصارات", "Open Shortcuts"), destination: URL(string: "shortcuts://")!)
                NavigationLink(L("راجع الرسايل", "Review messages"), value: Page.inbox)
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
                                ForEach(store.db.accounts) { a in Text(a.name).tag(Optional(a.id)) }
                            }
                        }
                        Text(
                            L("عدد العمليات", "Transactions")
                                + " · \(store.db.transactions.filter{$0.agentId == key}.count)"
                        ).font(.caption)
                    } label: {
                        Text(sources[key] ?? key)
                    }
                }
            } header: {
                Text(L("وكلاء الالتقاط", "Capture agents"))
            } footer: {
                Text(
                    L(
                        "اختار الحساب الحقيقي للمصدر. جيبك بيعالج التنبيهات عند فتحه. طلبات الدفع والمبالغ الملتبسة بتفضل للمراجعة.",
                        "Select the actual account for each source. Alerts are processed when Geebak opens. Requests and ambiguous amounts stay in review."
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
