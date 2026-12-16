import AVFoundation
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
            Section(L("المظهر", "Appearance")) {
                Picker(L("اللغة", "Language"), selection: $language) {
                    Text("System").tag("system")
                    Text("العربية").tag("ar")
                    Text("English").tag("en")
                }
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
                    if store.replace(v) {
                        store.filter = TxnFilter()
                        store.visit(0)
                    }
                }
            } message: { v in
                Text(
                    L(
                        "حسابات · \(v.accounts.count)   عمليات · \(v.transactions.count)   أصناف · \(v.stockItems.count)",
                        "\(v.accounts.count) accounts · \(v.transactions.count) entries · \(v.stockItems.count) items"))
            }
            .confirmationDialog(
                L("مسح نهائي للسجل والمخزون والتنبيهات؟", "Permanently erase your ledger, inventory and alerts?"),
                isPresented: $reset, titleVisibility: .visible
            ) {
                Button(L("مسح", "Erase"), role: .destructive) {
                    if store.replace(Ledger()) {
                        for i in ImportedAlert.load() { try? i.remove() }
                        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
                        store.filter = TxnFilter()
                        store.visit(0)
                    }
                }
            }
    }
    func row(_ page: Page, _ icon: String, _ title: String) -> some View {
        NavigationLink(value: page) { Label(title, systemImage: icon) }
    }
}
struct Sounds: View {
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
    @State var keyword = ""
    @State var category = "أخرى"
    @State var purpose = "OTHER"
    @State var name = ""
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
                TextField(L("جزء من الرسالة، # لأي رقم", "Message fragment, # for digits"), text: $keyword)
                TextField(L("اسم بديل اختياري", "Optional display name"), text: $name)
                Picker(L("التصنيف", "Category"), selection: $category) {
                    ForEach(store.db.allCategories, id: \.self) { Text(T($0)).tag($0) }
                }
                Picker(L("الغرض", "Purpose"), selection: $purpose) {
                    ForEach(purposes, id: \.self) { Text(purposeName($0)).tag($0) }
                }
                Button(L("إضافة قاعدة", "Add rule")) {
                    store.update {
                        $0.prefs.taxonomy.rules.insert(
                            UserRule(k: keyword.clean, c: category, p: purpose, n: name), at: 0)
                        $0.prefs.taxonomy.purposes[category] = purpose
                    }
                    keyword = ""
                    name = ""
                }.disabled(keyword.clean.isEmpty)
            }
            let rules = store.db.prefs.taxonomy.rules
            ForEach(rules.indices, id: \.self) { j in LabeledContent(rules[j].k, value: T(rules[j].c)) }
                .onDelete { ids in store.update { $0.prefs.taxonomy.rules.remove(atOffsets: ids) } }
        }.navigationTitle(L("التصنيفات والقواعد", "Categories & rules"))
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
    @EnvironmentObject var store: Store
    @State var values: [String: String] = [:]
    @State var weight = "1"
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
                if let g = p.grams(21) { LabeledContent(L("الجنيه الدهب", "Gold pound")) { Money(g * 8) } }
            }
        }.onAppear { load() }.navigationTitle(L("الدهب والعملات", "Gold & currencies"))
    }
}
struct AboutView: View {
    var body: some View {
        List {
            Section("Geebak · iOS 1.0 (5)") {
                Text(
                    L(
                        "تابع حساباتك ومصاريفك وفواتير الشركة ومخزون البيت من مكان واحد.",
                        "Accounts, expenses, company invoices and household inventory in one place."))
                Text(L("الجديد في النسخة", "What's new")).bold()
                Text(
                    L(
                        "تقارير وميزانيات، تصوير الفواتير، إدخال صوتي، مراجعة طلبات الدفع وتخصيص الأيقونة والنغمات.",
                        "Reports and budgets, receipt scanning, voice entry, payment request review, icons and sounds.")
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
