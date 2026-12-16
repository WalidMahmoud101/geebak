import SwiftUI
import UniformTypeIdentifiers
import UserNotifications

@MainActor
final class Store: ObservableObject {
    static let shared = Store()
    @Published private(set) var db = Ledger()
    @Published var error: String?
    @Published var openInbox = false
    @Published var filter = TxnFilter()
    @Published var path: [Page] = []
    @Published var tab = 0
    private var locked = false
    private var file: URL { URL.applicationSupportDirectory.appending(path: "Geebak.json") }
    private init() {
        if FileManager.default.fileExists(atPath: file.path) {
            do { db = try Ledger.decode(Data(contentsOf: file)) } catch {
                locked = true
                self.error = L(
                    "تعذر فتح السجل. بياناتك محفوظة من غير تغيير.",
                    "Cannot open the ledger. Your original file is untouched.")
            }
        }
    }
    func visit(_ destination: Int) {
        path = []
        tab = destination
    }
    @discardableResult
    func update(_ change: (inout Ledger) -> Void) -> Bool {
        guard !locked else {
            error = L("استرجع نسخة سليمة أولاً.", "Restore a valid backup first.")
            return false
        }
        var value = db
        change(&value)
        let lastID = value.insights.nextID
        value.monitor()
        guard replace(value) else { return false }
        for i in value.insights where i.id >= lastID {
            Task { await Bell.notify(i.title, body: L("افتح جيبك للتفاصيل", "Open Geebak for details")) }
        }
        return true
    }
    @discardableResult
    func replace(_ value: Ledger) -> Bool {
        do {
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(value).write(to: file, options: [.atomic, .completeFileProtectionUnlessOpen])
            db = value
            locked = false
            return true
        } catch {
            self.error = L("تعذر حفظ التغييرات.", "Could not save changes.")
            return false
        }
    }
    func drain() {
        autoBackup()
        let items = ImportedAlert.load().reversed()
        guard !locked else { return }
        if items.isEmpty {
            var trial = db
            trial.monitor()
            guard trial.insights.count != db.insights.count else { return }
        }
        if update({ value in
            for item in items { value.ingest(text: item.text, date: item.date, id: item.id, trusted: true) }
        }) {
            for item in items { try? item.remove() }
        }
    }
    func choose(_ purpose: String = "", account: Int? = nil, month: Date? = nil) {
        filter = TxnFilter(month: month ?? .now.month, period: month == nil ? 1 : 0, account: account, purpose: purpose)
        visit(1)
    }
}

struct BackupFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

@main
struct GeebakApp: App {
    @StateObject private var store = Store.shared
    @AppStorage("theme") private var theme = "system"
    @AppStorage("language") private var language = "system"
    @Environment(\.scenePhase) var phase
    init() { UNUserNotificationCenter.current().delegate = NotificationDelegate.shared }
    var body: some Scene {
        WindowGroup {
            let style = GeebakTheme.options.first { $0.id == theme } ?? GeebakTheme.options[0]
            RootView()
                .id(language)
                .tint(style.tint)
                .preferredColorScheme(style.scheme)
                .environmentObject(store)
                .environment(\.locale, Locale(identifier: arabic ? "ar_EG" : "en_GB"))
                .environment(\.layoutDirection, arabic ? .rightToLeft : .leftToRight)
                .task {
                    store.drain()
                    await store.refreshIfNeeded()
                }
                .onChange(of: phase) { _, value in if value == .active { store.drain() } }
                .onChange(of: store.openInbox, initial: true) { _, open in
                    if open {
                        store.path = [.inbox]
                        store.openInbox = false
                    }
                }
                .alert(
                    L("جيبك", "Geebak"),
                    isPresented: Binding(get: { store.error != nil }, set: { _ in store.error = nil })
                ) {
                    Button("OK") {}
                } message: {
                    Text(store.error ?? "")
                }
        }
    }
}

enum Page: Hashable {
    case settings, agents, company, stock, inbox, rates, about, rules, salary, budget, invoices, net
}
struct RootView: View {
    @EnvironmentObject var store: Store
    @State private var voice = false
    @ViewBuilder func route(_ page: Page) -> some View {
        switch page {
        case .settings: PreferencesView()
        case .agents: AgentsView()
        case .company: CompanyView()
        case .stock: Inventory()
        case .inbox: Inbox()
        case .rates: RatesView()
        case .about: AboutView()
        case .salary: SalaryView()
        case .budget: Budgets()
        case .rules: RulesView()
        case .invoices: Invoices()
        case .net: NetView()
        }
    }
    var body: some View {
        NavigationStack(path: $store.path) {
            Group {
                switch store.tab {
                case 1: Transactions()
                case 2: Reports()
                case 3: Accounts()
                default: Home()
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Page.self) { page in route(page).navigationBarTitleDisplayMode(.inline) }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack(spacing: 0) {
                tab(0, L("الرئيسية", "Home"), "house.fill")
                tab(1, L("العمليات", "Activity"), "receipt.fill")
                Button {
                    voice = true
                } label: {
                    Image(systemName: "mic.fill").font(.title2).foregroundStyle(.white)
                        .frame(width: 55, height: 55).background(Color.mintInk.gradient, in: Circle())
                        .shadow(color: Color.accentColor.opacity(0.23), radius: 7, y: 3)
                }.accessibilityLabel(L("سجّل بالصوت", "Voice entry"))
                tab(2, L("التقارير", "Reports"), "chart.pie.fill")
                tab(3, L("الحسابات", "Accounts"), "wallet.bifold.fill")
            }.padding(.horizontal, 8).padding(.vertical, 6)
                .background(.regularMaterial).overlay(alignment: .top) { Divider() }
        }
        .sheet(isPresented: $voice) { VoiceView(company: store.path.last == .company) }
    }
    func tab(_ index: Int, _ name: String, _ symbol: String) -> some View {
        Button {
            store.visit(index)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: symbol).font(.system(size: 19, weight: .semibold))
                Text(name).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
            }.frame(maxWidth: .infinity, minHeight: 50).contentShape(Rectangle())
        }.foregroundStyle(store.tab == index ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            .accessibilityAddTraits(store.tab == index ? .isSelected : [])
    }
}

extension Store {
    private var storage: URL { file.deletingLastPathComponent().appendingPathComponent("Recovery", isDirectory: true) }
    var snapshots: [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: storage, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent > $1.lastPathComponent }
    }
    func checkpoint(_ daily: Bool = false) throws {
        guard !locked else { throw CocoaError(.fileReadCorruptFile) }
        let dir = storage
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent(
            String(Int64(daily ? Date.now.day.ms : Date.now.ms)) + (daily ? "-daily.json" : "-before.json"))
        guard !FileManager.default.fileExists(atPath: url.path) else { return }
        try JSONEncoder().encode(db).write(to: url, options: [.atomic, .completeFileProtection])
        if daily {
            for item in snapshots.filter({ $0.lastPathComponent.hasSuffix("-daily.json") }).dropFirst(7) {
                try FileManager.default.removeItem(at: item)
            }
        }
    }
    func autoBackup() {
        guard !locked, UserDefaults.standard.bool(forKey: "dailyBackup"),
            FileManager.default.fileExists(atPath: file.path)
        else { return }
        do { try checkpoint(true) } catch { self.error = error.localizedDescription }
    }
    func restoring(_ value: Ledger) -> Bool {
        do {
            if !locked { try checkpoint() }
            if replace(value) {
                filter = TxnFilter()
                return true
            }
        } catch { self.error = error.localizedDescription }
        return false
    }
    func eraseRecovery() throws {
        if FileManager.default.fileExists(atPath: storage.path) { try FileManager.default.removeItem(at: storage) }
    }
}
