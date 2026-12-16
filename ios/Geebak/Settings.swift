import AVFoundation
import Charts
import SwiftUI
import UserNotifications

struct PreferencesView: View {
    @EnvironmentObject var store: Store
    @AppStorage("language") var language = "system"
    @AppStorage("theme") var theme = "system"
    @AppStorage("hideBalances") var hidden = false
    @State var importing = false
    @State var exporting = false
    @State var backup: BackupFile?
    @State var pending: Ledger?
    @State var reset = false
    @State var icon = UIApplication.shared.alternateIconName ?? ""
    var body: some View {
        List {
            Section(L("لغة التطبيق", "App language")) {
                HStack(spacing: 10) {
                    languageButton("ar", "العربية")
                    languageButton("en", "English")
                }
                Button {
                    language = "system"
                } label: {
                    HStack {
                        Label(L("حسب لغة الآيفون", "Use device language"), systemImage: "globe")
                        Spacer()
                        if language == "system" { Image(systemName: "checkmark") }
                    }
                }.accessibilityIdentifier("language.system")
            }
            Section(L("المظهر", "Appearance")) {
                DisclosureGroup(L("ثيمات جيبك", "Geebak themes")) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 88))], spacing: 14) {
                        ForEach(GeebakTheme.options) { option in
                            Button {
                                theme = option.id
                            } label: {
                                VStack {
                                    RoundedRectangle(cornerRadius: 14).fill(option.tint.gradient).frame(height: 48)
                                        .overlay {
                                            if theme == option.id {
                                                Image(systemName: "checkmark.circle.fill").foregroundStyle(
                                                    .white, .black)
                                            }
                                        }
                                    Text(option.title).font(.caption2).foregroundStyle(.primary)
                                }
                            }.buttonStyle(.plain)
                        }
                    }
                }
                if UIApplication.shared.supportsAlternateIcons {
                    DisclosureGroup(L("أيقونة الشاشة الرئيسية", "Home screen icon")) {
                        let names = ["", "Ocean", "Slate", "Plum", "Copper", "Olive", "Midnight"]
                        let colors: [Color] = [.mintInk, .blue, .gray, .purple, .brown, .green, .indigo]
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 55))]) {
                            ForEach(names.indices, id: \.self) { i in
                                Button {
                                    let name = names[i]
                                    UIApplication.shared.setAlternateIconName(name.isEmpty ? nil : name) { err in
                                        Task { @MainActor in
                                            if let err { store.error = err.localizedDescription } else { icon = name }
                                        }
                                    }
                                } label: {
                                    Text("ج").font(.title.bold()).foregroundStyle(.white).frame(width: 48, height: 48)
                                        .background(colors[i], in: RoundedRectangle(cornerRadius: 12))
                                        .overlay(alignment: .topTrailing) {
                                            if icon == names[i] {
                                                Image(systemName: "checkmark.circle.fill").foregroundStyle(
                                                    .white, .black)
                                            }
                                        }
                                }.buttonStyle(.plain).accessibilityLabel(names[i].isEmpty ? "Geebak" : names[i])
                            }
                        }
                    }
                }
                Toggle(L("إخفاء المبالغ", "Hide amounts"), isOn: $hidden)
            }
            Section {
                row(.agents, "cpu", L("الوكلاء والاختصارات", "Agents & Shortcuts"))
                row(.inbox, "bell.badge", L("التنبيهات وطلبات الدفع", "Alerts & payment requests"))
                NavigationLink {
                    Sounds()
                } label: {
                    Label(L("نغمات جيبك والتنبيهات", "Tones & notifications"), systemImage: "speaker.wave.2")
                }
                row(.rules, "tag", L("التصنيفات والقواعد", "Categories & rules"))
                row(.budget, "target", L("الميزانيات", "Budgets"))
                row(.salary, "calendar", L("المرتب وحدود التنبيه", "Salary & thresholds"))
                row(.rates, "dollarsign.circle", L("الدهب والعملات", "Gold & currencies"))
            }
            Section {
                NavigationLink {
                    RecoveryView()
                } label: {
                    Label(L("نسخة يومية وابدأ من جديد", "Daily backups & reset"), systemImage: "clock.arrow.circlepath")
                }
                Button(L("استيراد نسخة جيبك", "Import Geebak backup")) { importing = true }
                Button(L("تصدير نسخة احتياطية", "Export backup")) {
                    do {
                        backup = BackupFile(data: try JSONEncoder().encode(store.db))
                        exporting = true
                    } catch { store.error = error.localizedDescription }
                }
                Button(L("مسح كل البيانات", "Erase ledger"), role: .destructive) { reset = true }
            } header: {
                Text(L("النسخ الاحتياطي", "Backups"))
            } footer: {
                Text(
                    L(
                        "الملف فيه بياناتك ونصوص التنبيهات. خزّنه في مكان آمن.",
                        "Backups include alert text and financial data. Keep the file private."))
            }
            row(.about, "info.circle", L("عن جيبك", "About Geebak"))
        }.navigationTitle(L("الإعدادات", "Settings"))
            .fileExporter(
                isPresented: $exporting, document: backup, contentType: .json, defaultFilename: "Geebak-backup"
            ) { if case .failure(let err) = $0 { store.error = err.localizedDescription } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                do {
                    let url = try result.get()
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    pending = try Ledger.decode(Data(contentsOf: url))
                } catch { store.error = L("النسخة غير صالحة.", "Invalid Geebak backup.") }
            }.confirmationDialog(
                L("استبدال بياناتك الحالية بالنسخة؟", "Replace current data with backup?"),
                isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                titleVisibility: .visible, presenting: pending
            ) { v in
                Button(L("استبدال", "Replace"), role: .destructive) {
                    if store.restoring(v) {
                        store.filter = TxnFilter()
                        store.visit(0)
                    }
                }
            } message: { v in
                Text(
                    L(
                        "حسابات · \(v.accounts.count)   عمليات · \(v.transactions.count)   أصناف · \(v.stockItems.count)",
                        "Accounts · \(v.accounts.count)   Entries · \(v.transactions.count)   Items · \(v.stockItems.count)"
                    ))
            }
            .confirmationDialog(
                L("مسح نهائي لكل البيانات والنسخ الداخلية؟", "Permanently erase the ledger and all local backups?"),
                isPresented: $reset, titleVisibility: .visible
            ) {
                Button(L("مسح", "Erase"), role: .destructive) {
                    if store.replace(Ledger()) {
                        do { try store.eraseRecovery() } catch { store.error = error.localizedDescription }
                        for i in ImportedAlert.load() { try? i.remove() }
                        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
                        store.filter = TxnFilter()
                        store.visit(0)
                    }
                }
            }
    }
    func languageButton(_ value: String, _ name: String) -> some View {
        let selected = language == value
        return Button {
            language = value
        } label: {
            HStack(spacing: 6) {
                if selected { Image(systemName: "checkmark.circle.fill") }
                Text(name).font(.headline)
            }.frame(maxWidth: .infinity, minHeight: 46)
                .background(Color.accentColor.opacity(selected ? 0.16 : 0.06), in: RoundedRectangle(cornerRadius: 12))
        }.buttonStyle(.borderless).accessibilityIdentifier("language." + value)
            .accessibilityAddTraits(selected ? .isSelected : [])
    }
    func row(_ page: Page, _ icon: String, _ title: String) -> some View {
        NavigationLink(value: page) { Label(title, systemImage: icon) }
    }
}
struct Sounds: View {
    @AppStorage("showAlertAmount") var amounts = false
    @AppStorage("notifications") var enabled = false
    @AppStorage("haptic") var haptic = false
    @AppStorage("tone") var tone = "bell"
    @AppStorage("volume") var volume = "60"
    @State var player: AVAudioPlayer?
    @State var denied = false
    var body: some View {
        Form {
            Toggle(L("تنبيهات جيبك", "Geebak notifications"), isOn: $enabled).onChange(of: enabled) { _, on in
                if on {
                    Task {
                        let granted =
                            (try? await UNUserNotificationCenter.current().requestAuthorization(options: [
                                .alert, .sound, .badge,
                            ])) == true
                        enabled = granted
                        denied = !granted
                    }
                }
            }
            if denied {
                Link(
                    L("السماح من الإعدادات", "Allow in Settings"),
                    destination: URL(string: UIApplication.openSettingsURLString)!)
            }
            Toggle(L("إظهار المبلغ في الإشعار", "Show amount in notification"), isOn: $amounts)
            DisclosureGroup(L("نغمات جيبك", "Geebak tones")) {
                Picker(L("النغمة", "Tone"), selection: $tone) {
                    Text(L("صامت", "Silent")).tag("silent")
                    Text(L("جرس", "Bell")).tag("bell")
                    Text(L("قطرة", "Drop")).tag("drop")
                    Text(L("لمعة", "Spark")).tag("spark")
                }
                Picker(L("الصوت", "Volume"), selection: $volume) {
                    ForEach(["25", "60", "100"], id: \.self) { Text($0 + "%").tag($0) }
                }.pickerStyle(.segmented)
                Toggle(L("اهتزاز داخل التطبيق", "In-app vibration"), isOn: $haptic)
                Button(L("جرّب النغمة", "Preview")) {
                    if haptic { UINotificationFeedbackGenerator().notificationOccurred(.success) }
                    player?.stop()
                    if let name = Bell.file, let url = Bundle.main.url(forResource: name, withExtension: nil) {
                        player = try? AVAudioPlayer(contentsOf: url)
                        player?.play()
                    }
                }
            }
            Text(
                L(
                    "صوت واهتزاز الإشعارات خارج جيبك حسب إعدادات النظام.",
                    "Background sound and vibration follow system settings.")
            ).font(.caption)
        }.navigationTitle(L("التنبيهات", "Notifications"))
    }
}
struct SalaryView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var salary = Salary()
    @State var amount = ""
    @State var low = ""
    @State var large = ""
    var body: some View {
        Form {
            TextField(L("اسم جهة العمل في الرسالة", "Employer as shown in message"), text: $salary.payer)
            Stepper(
                salary.day == 0
                    ? L("ميعاد القبض غير محدد", "Payday off") : L("يوم القبض", "Payday") + " · \(salary.day)",
                value: $salary.day, in: 0...31)
            AmountField(label: L("المرتب بالجنيه", "Salary · EGP"), value: $amount)
            Toggle(L("نفس المبلغ بالظبط", "Exact amount only"), isOn: $salary.exact)
            Section(L("حدود التنبيه بالجنيه", "Alert thresholds · EGP")) {
                AmountField(label: L("رصيد منخفض", "Low balance"), value: $low)
                AmountField(label: L("مصروف كبير", "Large expense"), value: $large)
            }
        }.onAppear {
            let p = store.db.prefs
            salary = p.salary
            amount = salary.amount.raw
            low = p.low.raw
            large = p.large.raw
        }
        .navigationTitle(L("المرتب والتنبيهات", "Salary & alerts"))
        .toolbar {
            Button(L("حفظ", "Save")) {
                guard let a = decimal(amount), let b = decimal(low), let c = decimal(large) else { return }
                salary.amount = a
                if store.update({
                    $0.prefs.salary = salary
                    $0.prefs.low = b
                    $0.prefs.large = c
                }) {
                    dismiss()
                }
            }.disabled([amount, low, large].contains { (decimal($0) ?? -1) < 0 })
        }
    }
}
struct RulesView: View {
    @EnvironmentObject var store: Store
    @State var editing: Int?
    @State var showRule = false
    @State var category = "أخرى"
    @State var purpose = "OTHER"
    @State var custom = ""
    var body: some View {
        Form {
            Section(L("تصنيف جديد", "New category")) {
                TextField(L("التصنيف", "Category"), text: $custom)
                Button(L("إضافة", "Add")) {
                    let c = custom.clean
                    store.update { $0.prefs.taxonomy.custom.append(c) }
                    category = c
                    custom = ""
                }.disabled(custom.clean.isEmpty || store.db.allCategories.contains(custom.clean))
            }
            Section(L("قاعدة للتصنيف التلقائي", "Automatic classification")) {
                Picker(L("التصنيف", "Category"), selection: $category) {
                    ForEach(store.db.allCategories, id: \.self) { Text(T($0)).tag($0) }
                }
                Picker(L("الغرض", "Purpose"), selection: $purpose) {
                    ForEach(purposes, id: \.self) { Text(purposeName($0)).tag($0) }
                }
                Button(L("تثبيت الغرض للتصنيف", "Set category purpose")) {
                    store.update { $0.prefs.taxonomy.purposes[category] = purpose }
                }
                Button(L("إضافة قاعدة", "Add rule")) {
                    editing = nil
                    showRule = true
                }
            }
            let rules = store.db.prefs.taxonomy.rules
            ForEach(rules.indices, id: \.self) { j in
                Button {
                    editing = j
                    showRule = true
                } label: {
                    LabeledContent(rules[j].k, value: T(rules[j].c))
                }
            }
            .onDelete { ids in store.update { $0.prefs.taxonomy.rules.remove(atOffsets: ids) } }
        }.navigationTitle(L("التصنيفات والقواعد", "Categories & rules"))
            .onChange(of: category) { _, c in
                purpose =
                    store.db.prefs.taxonomy.purposes[c] ?? android.rules.first { $0.category == c }?.purpose ?? "OTHER"
            }
            .sheet(isPresented: $showRule) {
                let rules = store.db.prefs.taxonomy.rules
                if let editing, rules.indices.contains(editing) {
                    RuleEditor(index: editing, rule: rules[editing])
                } else {
                    RuleEditor(rule: UserRule(k: "", c: category, p: purpose))
                }
            }
    }
}
extension Store {
    func refreshIfNeeded() async {
        if db.prefs.autoRates && Date.now.ms - (db.prefs.ratesAt ?? 0) > 86_400_000 { await refreshRates() }
    }
    func refreshRates() async {
        struct FX: Decodable { let rates: [String: Decimal] }
        struct Gold: Decodable { let price: Decimal }
        do {
            let (data, _) = try await URLSession.shared.data(
                from: URL(string: "https://open.er-api.com/v6/latest/USD")!)
            let fx = try JSONDecoder().decode(FX.self, from: data).rates
            guard let usd = fx["EGP"], usd > 0 else { throw URLError(.badServerResponse) }
            update { v in
                for key in currencies { if let n = fx[key], n > 0 { v.prefs.rates[key] = (usd / n).rounded(8) } }
                v.prefs.ratesAt = Date.now.ms
            }
            let (quote, _) = try await URLSession.shared.data(from: URL(string: "https://api.gold-api.com/price/XAU")!)
            let price = try JSONDecoder().decode(Gold.self, from: quote).price
            guard price > 0 else { throw URLError(.badServerResponse) }
            update {
                $0.prefs.gold = price
                $0.prefs.goldAt = Date.now.ms
                $0.prefs.goldHistory[String(Date.now.day.ms)] = price
            }
        } catch {
            self.error = L(
                "تعذر تحديث كل الأسعار. راجع تاريخ آخر تحديث.",
                "Some prices could not refresh. Check the last update time.")
        }
    }
}
struct RatesView: View {
    @AppStorage("displayCode") private var displayCode = "AUTO"
    @EnvironmentObject var store: Store
    @State var values: [String: String] = [:]
    @State var weight = "1"
    @State var from = "USD"
    @State var to = "EGP"
    @State var amount = "1"
    @State var running = false
    var p: Preferences { store.db.prefs }
    func load() {
        values = p.rates.mapValues(\.raw)
        values["XAU"] = p.gold?.raw
        values["%"] = p.premium.raw
    }
    var body: some View {
        Form {
            Section {
                Picker(L("عرض المبالغ", "Display currency"), selection: $displayCode) {
                    Text(L("الأصلية", "Original")).tag("AUTO")
                    Text("EGP").tag("EGP")
                    Text("USD").tag("USD")
                }.pickerStyle(.segmented)
                if displayCode == "USD" && p.rate("USD") == nil {
                    Text(
                        L(
                            "سجّل سعر الدولار أو حدّث الأسعار علشان يظهر التحويل.",
                            "Add a USD rate or refresh prices to see conversions.")
                    )
                    .font(.footnote).foregroundStyle(.orange)
                }
            } header: {
                Text(L("عرض المبالغ", "Display currency"))
            } footer: {
                Text(
                    L(
                        "التحويل تقريبي بسعر الصرف الحالي. هتفضل شايف المبلغ الأصلي، والفواتير مش هتتغير.",
                        "Estimates use current rates. Original amounts stay visible and invoices keep their currency."))
            }
            Section {
                AmountField(label: L("تحويل عملة", "Convert"), value: $amount)
                HStack {
                    Picker(L("من", "From"), selection: $from) { ForEach(currencies, id: \.self) { Text($0) } }
                    Button {
                        let a = from
                        from = to
                        to = a
                    } label: {
                        Image(systemName: "arrow.left.arrow.right")
                    }.buttonStyle(.borderless)
                    Picker(L("إلى", "To"), selection: $to) { ForEach(currencies, id: \.self) { Text($0) } }
                }
                if let n = decimal(amount), let output = store.db.converted(n, from, to) {
                    Money(output, to).font(.title.bold())
                } else {
                    Text(L("حدّث أسعار العملتين", "Update both rates")).font(.caption)
                }
            }
            Section {
                Button(L("تحديث الأسعار", "Refresh prices")) {
                    running = true
                    Task {
                        await store.refreshRates()
                        load()
                        running = false
                    }
                }.disabled(running)
                if running { ProgressView() }
                Toggle(
                    L("تحديث يومي عند الفتح", "Refresh daily on opening"),
                    isOn: Binding(get: { p.autoRates }, set: { on in store.update { $0.prefs.autoRates = on } }))
                if let ms = p.ratesAt { Text(dateOf(ms), style: .date) }
            } footer: {
                Text("ExchangeRate-API · Gold API")
            }
            Section(L("سعر الوحدة بالجنيه", "EGP per unit")) {
                ForEach(["USD", "EUR", "GBP", "SAR", "AED", "XAU", "%"], id: \.self) { k in
                    AmountField(
                        label: k == "XAU"
                            ? L("الأوقية بالدولار", "Gold ounce · USD")
                            : k == "%" ? L("علاوة محلية %", "Premium %") : k,
                        value: Binding(get: { values[k] ?? "" }, set: { values[k] = $0 }))
                }
                Button(L("احفظ الأسعار اليدوية", "Save manual prices")) {
                    store.update { v in
                        for (k, val) in values {
                            if k == "%" {
                                v.prefs.premium = decimal(val) ?? 0
                            } else if k == "XAU" {
                                v.prefs.gold = decimal(val)
                                v.prefs.goldAt = Date.now.ms
                            } else {
                                v.prefs.rates[k] = decimal(val)
                            }
                        }
                        v.prefs.ratesAt = Date.now.ms
                        v.prefs.autoRates = false
                    }
                }.disabled(
                    values.contains { k, val in !val.isEmpty && (decimal(val) ?? -1000) <= (k == "%" ? -100 : 0) })
            }
            Section(L("حاسبة الدهب", "Gold calculator")) {
                if let date = p.goldAt { Text(dateOf(date), style: .date) }
                AmountField(label: L("الوزن بالجرام", "Grams"), value: $weight)
                ForEach([24, 21, 18, 14], id: \.self) { k in
                    if let g = p.grams(k) { LabeledContent("\(k)K") { Money(g * (decimal(weight) ?? 0)) } }
                }
                if let g = p.grams(24) {
                    LabeledContent(L("الأوقية", "Troy ounce")) { Money(g * Decimal(string: "31.1034768")!) }
                }
                if let g = p.grams(21) { LabeledContent(L("الجنيه الدهب", "Gold pound")) { Money(g * 8) } }
            }
            if !p.goldHistory.isEmpty {
                Section(L("سعر الأوقية بالدولار", "Ounce price in USD")) {
                    let dates = p.goldHistory.keys.sorted().suffix(30)
                    Chart(Array(dates), id: \.self) { key in
                        let x = dateOf(Double(key) ?? 0)
                        let y = p.goldHistory[key]?.double ?? 0
                        LineMark(x: .value("Date", x), y: .value("USD", y)).symbol(.circle)
                    }.frame(height: 165)
                }
            }
        }.onAppear { load() }.navigationTitle(L("الدهب والعملات", "Gold & currencies"))
    }
}
struct AboutView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        List {
            Section(L("سجلك", "Your ledger")) {
                LabeledContent(L("الحسابات", "Accounts"), value: String(store.db.visibleAccounts.count))
                LabeledContent(L("العمليات", "Transactions"), value: String(store.db.visibleEntries.count))
                LabeledContent(L("الفواتير", "Invoices"), value: String(store.db.invoices.count))
                LabeledContent(L("أصناف المخزون", "Inventory items"), value: String(store.db.stockItems.count))
                NavigationLink(L("الوكلاء", "Agents"), value: Page.agents)
                Link("GitHub", destination: URL(string: "https://github.com/WalidMahmoud101/geebak")!)
            }
            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
            let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
            Section("Geebak · iOS " + version + " (" + build + ")") {
                Text(
                    L(
                        "تابع حساباتك ومصاريفك وفواتير الشركة ومخزون البيت من مكان واحد.",
                        "Accounts, expenses, company invoices and household inventory in one place."))
                Text(L("الجديد في النسخة", "What's new")).bold()
                Text(
                    L(
                        "بدّل اللغة من الرئيسية وابحث في المخزون بالعربي أو الإنجليزي. راجع حركة كل حساب، وعدّل العمليات من التقارير، واختار بنود فاتورة الشركة.",
                        "Switch languages on Home and search inventory in Arabic or English. Review account activity, edit transactions from reports and choose which expenses to invoice."
                    )
                )
                Text(
                    L(
                        "استيراد نسخة أندرويد بقى يشمل الفلاتر المحفوظة وسجل أسعار الدهب.",
                        "Android backups now import saved filters and gold price history."
                    )
                )
            }
            Section(L("الخصوصية", "Privacy")) {
                Text(
                    L(
                        "السجل محفوظ على جهازك. الصور بتتحلل محليًا. Apple ممكن تعالج الصوت. تحديث الأسعار بيتصل بمزوّدي الأسعار من غير إرسال بيانات حساباتك.",
                        "Your ledger stays on this device. Receipt recognition runs locally. Apple may process speech. Rate requests contact providers without sending account data."
                    ))
                Link(
                    L("سياسة الخصوصية", "Privacy policy"),
                    destination: URL(string: "https://walidmahmoud101.github.io/geebak/privacy-ios.html")!)
                Link("TestFlight", destination: URL(string: "itms-beta://")!)
            }
        }.navigationTitle(L("عن جيبك", "About Geebak"))
    }
}

struct RecoveryView: View {
    @EnvironmentObject var store: Store
    @AppStorage("dailyBackup") var enabled = false
    @State var files: [URL] = []
    @State var pending: Ledger?
    @State var reset = 0
    @State var deleting: URL?
    @State var message = ""
    var body: some View {
        List {
            Section {
                Toggle(L("نسخة يومية عند فتح جيبك", "Daily backup on opening"), isOn: $enabled)
                    .onChange(of: enabled) { _, on in
                        if on {
                            store.autoBackup()
                            refresh()
                        }
                    }
                Button(L("احفظ نسخة على الجهاز", "Save a local copy")) {
                    do {
                        try store.checkpoint()
                        refresh()
                    } catch { message = error.localizedDescription }
                }
            } footer: {
                Text(
                    L(
                        "آخر ٧ نسخ يومية بتفضل على الجهاز. صدّر نسخة من الإعدادات لو ناوي تحذف التطبيق.",
                        "The latest 7 daily copies stay on device. Export separately before uninstalling."))
            }
            Section {
                Button(L("احتفظ بعمليات الشهر ده بس", "Keep activity since this month")) { reset = 1 }
                Button(L("مسح العمليات مع الاحتفاظ بالأرصدة", "Clear activity and keep balances")) { reset = 2 }
                Button(L("ابدأ من الصفر", "Start over"), role: .destructive) { reset = 3 }
            } header: {
                Text(L("ابدأ من جديد", "Reset"))
            } footer: {
                Text(
                    L(
                        "هنحفظ نسخة قبل التنفيذ. تقدر ترجعها من هنا. المسح النهائي من الإعدادات بيمسح النسخ الداخلية كمان.",
                        "A recovery copy is saved before resetting. Permanent erasure in Settings removes local copies too."
                    ))
            }
            Section(L("استرجاع ومعاينة", "Preview and restore")) {
                ForEach(files, id: \.self) { url in
                    HStack {
                        Button {
                            do { pending = try Ledger.decode(Data(contentsOf: url)) } catch {
                                message = error.localizedDescription
                            }
                        } label: {
                            let t = Double(url.lastPathComponent.split(separator: "-")[0]) ?? 0
                            VStack(alignment: .leading) {
                                Text(
                                    url.lastPathComponent.contains("daily")
                                        ? L("نسخة يومية", "Daily backup") : L("نسخة استرجاع", "Recovery copy"))
                                Text(dateOf(t).geebakDate(date: .abbreviated, time: .standard)).font(.caption)
                            }
                        }
                        Spacer()
                        ShareLink(item: url) { Image(systemName: "square.and.arrow.up") }
                    }.buttonStyle(.borderless)
                        .swipeActions {
                            Button(role: .destructive) {
                                deleting = url
                            } label: {
                                Image(systemName: "trash")
                            }
                        }
                }
            }
            if !message.isEmpty { Text(message).foregroundStyle(.red) }
        }.onAppear { refresh() }.navigationTitle(L("النسخ والاسترجاع", "Backup & recovery"))
            .confirmationDialog(
                L("حفظ نسخة ثم إعادة الضبط؟", "Back up and reset?"),
                isPresented: Binding(get: { reset > 0 }, set: { if !$0 { reset = 0 } }), titleVisibility: .visible,
                presenting: Optional(reset)
            ) { mode in
                Button(L("تأكيد", "Confirm"), role: .destructive) {
                    var next = store.db
                    if mode == 3 {
                        next = Ledger()
                    } else if mode == 1 || mode == 2 {
                        let cut = mode == 2 ? Double.infinity : Date.now.month.ms
                        next.transactions.removeAll { $0.timestamp < cut }
                        next.insights.removeAll { $0.timestamp < cut }
                        for i in next.accounts.indices { next.accounts[i].balanceAt = Date.now.ms }
                    } else {
                        return
                    }
                    if store.restoring(next) { refresh() }
                }
            }
            .confirmationDialog(
                L("استبدال البيانات؟", "Replace current data?"),
                isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                titleVisibility: .visible, presenting: pending
            ) { v in
                Button(L("استرجاع", "Restore"), role: .destructive) { if store.restoring(v) { refresh() } }
            } message: { v in
                Text(
                    L(
                        "\(v.accounts.count) حساب · \(v.transactions.count) عملية · \(v.stockItems.count) صنف · \(v.invoices.count) فاتورة",
                        "Accounts · \(v.accounts.count)   Entries · \(v.transactions.count)   Items · \(v.stockItems.count)   Invoices · \(v.invoices.count)"
                    ))
            }
            .confirmationDialog(
                L("حذف النسخة نهائيًا؟", "Delete this copy forever?"),
                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                titleVisibility: .visible, presenting: deleting
            ) { url in
                Button(L("حذف", "Delete"), role: .destructive) {
                    do {
                        try FileManager.default.removeItem(at: url)
                        refresh()
                    } catch { message = error.localizedDescription }
                }
            }
    }
    func refresh() { files = store.snapshots }
}
struct RuleEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    var index: Int?
    @State var rule: UserRule
    @State var parts = ""
    @State var apply = false
    var prepared: UserRule {
        var result = rule
        let words = parts.components(separatedBy: .newlines).map(\.clean).filter { !$0.isEmpty }
        result.k = words.first ?? ""
        result.x = Array(words.dropFirst())
        return result
    }
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextEditor(text: $parts).frame(minHeight: 90)
                } header: {
                    Text(L("كل جزء في سطر", "One pattern per line"))
                } footer: {
                    Text(L("يكفي تطابق سطر واحد. استخدم # مكان أي رقم.", "Any line matches. Use # for digits."))
                }
                Toggle(
                    L("ابحث في الرسالة كلها", "Search full message"),
                    isOn: Binding(get: { rule.m != false }, set: { rule.m = $0 }))
                Picker(L("الاتجاه", "Direction"), selection: Binding(get: { rule.d ?? "" }, set: { rule.d = $0 })) {
                    Text(L("الاتنين", "Both")).tag("")
                    ForEach(Direction.allCases, id: \.self) { d in Text(d.name).tag(d.rawValue) }
                }
                Picker(L("التصنيف", "Category"), selection: $rule.c) {
                    ForEach(store.db.allCategories, id: \.self) { Text(T($0)).tag($0) }
                }
                Picker(L("الغرض", "Purpose"), selection: Binding(get: { rule.p ?? "OTHER" }, set: { rule.p = $0 })) {
                    ForEach(purposes, id: \.self) { Text(purposeName($0)).tag($0) }
                }
                TextField(L("الاسم البديل", "Display name"), text: Binding(get: { rule.n ?? "" }, set: { rule.n = $0 }))
                if !parts.clean.isEmpty {
                    let selected = store.db.recategorized(prepared)
                    Toggle(L("طبّق على القديم", "Apply to past entries") + " · \(selected.count)", isOn: $apply)
                    if apply { ForEach(selected.prefix(8)) { e in EntryRow(entry: e) } }
                }
            }.navigationTitle(L("قاعدة التصنيف", "Category rule")).navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    EditBar(enabled: !parts.clean.isEmpty) {
                        let current = prepared
                        return store.update { db in
                            if let index, db.prefs.taxonomy.rules.indices.contains(index) {
                                db.prefs.taxonomy.rules[index] = current
                            } else {
                                db.prefs.taxonomy.rules.insert(current, at: 0)
                            }
                            if apply {
                                let changes = Dictionary(
                                    uniqueKeysWithValues: db.recategorized(current).map { ($0.id, $0) })
                                for i in db.transactions.indices {
                                    if let e = changes[db.transactions[i].id] { db.transactions[i] = e }
                                }
                            }
                        }
                    }
                }
        }.onAppear { parts = ([rule.k] + (rule.x ?? [])).joined(separator: "\n") }
    }
}
