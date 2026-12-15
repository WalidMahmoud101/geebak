import SwiftUI
import UniformTypeIdentifiers

struct Account: Codable, Identifiable {
    var id: Int
    var name: String
    var balance: Decimal
    var currency: String
}

struct Entry: Codable, Identifiable {
    var id: Int
    var accountId: Int?
    var amount: Decimal
    var currency: String
    var direction: Direction
    var timestamp: Double
    var merchant: String?
    var note: String?
    var reimbursable: Bool?
    var reimbursedAt: Double?
    var excluded: Bool?
    var source: String?
    var signed: Decimal { direction == .income ? amount : -amount }
    var date: Date { Date(timeIntervalSince1970: timestamp / 1000) }
}

enum Direction: String, Codable, CaseIterable {
    case income = "IN", expense = "OUT"
}

struct Ledger: Codable {
    let magic: String
    let format: Int
    var accounts: [Account]
    var transactions: [Entry]

    static let empty = Ledger(magic: "geebak-ios-backup", format: 1, accounts: [], transactions: [])

    static func decode(_ data: Data) throws -> Ledger {
        let value = try JSONDecoder().decode(Ledger.self, from: data)
        guard ["nabd-backup", "geebak-ios-backup"].contains(value.magic), value.format == 1,
              Set(value.accounts.map(\.id)).count == value.accounts.count,
              Set(value.transactions.map(\.id)).count == value.transactions.count,
              value.transactions.allSatisfy({ $0.amount > 0 && $0.timestamp.isFinite }) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return Ledger(magic: "geebak-ios-backup", format: value.format, accounts: value.accounts, transactions: value.transactions)
    }

    mutating func save(_ entry: Entry) {
        if let index = transactions.firstIndex(where: { $0.id == entry.id }) {
            adjust(transactions[index], multiplier: -1)
            transactions[index] = entry
        } else {
            transactions.append(entry)
        }
        adjust(entry, multiplier: 1)
    }

    mutating func remove(_ entry: Entry) {
        guard let index = transactions.firstIndex(where: { $0.id == entry.id }) else { return }
        adjust(transactions.remove(at: index), multiplier: -1)
    }

    private mutating func adjust(_ entry: Entry, multiplier: Decimal) {
        guard entry.source == "MANUAL", entry.excluded != true,
              let index = accounts.firstIndex(where: { $0.id == entry.accountId && $0.currency == entry.currency }) else { return }
        accounts[index].balance += entry.signed * multiplier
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
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

@main
struct GeebakApp: App {
    var body: some Scene { WindowGroup { LedgerScreen() } }
}

struct LedgerScreen: View {
    @State private var ledger = Ledger.empty
    @State private var editor: Entry?
    @State private var addingAccount = false
    @State private var accountName = ""
    @State private var openingBalance = ""
    @State private var currency = "EGP"
    @State private var importing = false
    @State private var pendingImport: Ledger?
    @State private var exporting = false
    @State private var exportFile: BackupFile?
    @State private var error = ""
    @State private var showError = false
    @State private var loaded = false
    @State private var confirmReset = false
    @AppStorage("theme") private var theme = "system"

    private var file: URL { URL.applicationSupportDirectory.appending(path: "Geebak.json") }
    private let currencies = ["EGP", "USD", "EUR", "GBP", "SAR", "AED"]

    var body: some View {
        TabView {
            NavigationStack { accountsView }
                .tabItem { Label("Accounts", systemImage: "wallet.bifold") }
            NavigationStack { entriesView(company: false) }
                .tabItem { Label("Transactions", systemImage: "list.bullet.rectangle") }
            NavigationStack { entriesView(company: true) }
                .tabItem { Label("Company", systemImage: "briefcase") }
            NavigationStack { settingsView }
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(Color(red: 0.09, green: 0.48, blue: 0.37))
        .preferredColorScheme(theme == "dark" ? .dark : theme == "light" ? .light : nil)
        .task {
            guard !loaded else { return }
            loaded = true
            guard FileManager.default.fileExists(atPath: file.path) else { return }
            do { ledger = try Ledger.decode(Data(contentsOf: file)) }
            catch { fail("The saved ledger could not be opened.") }
        }
        .sheet(item: $editor) { entry in
            EntryEditor(entry: entry, accounts: ledger.accounts, onSave: { updated in
                var next = ledger
                next.save(updated)
                return persist(next)
            }, onDelete: ledger.transactions.contains { $0.id == entry.id } ? {
                var next = ledger
                next.remove(entry)
                return persist(next)
            } : nil)
        }
        .alert("New account", isPresented: $addingAccount) {
            TextField("Account name", text: $accountName)
            TextField("Opening balance", text: $openingBalance).keyboardType(.decimalPad)
            TextField("Currency code", text: $currency).textInputAutocapitalization(.characters)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                let code = currency.trimmingCharacters(in: .whitespaces).uppercased()
                let name = accountName.trimmingCharacters(in: .whitespaces)
                guard !name.isEmpty, currencies.contains(code), let amount = decimal(openingBalance) else {
                    fail("Enter a name, a valid opening balance, and a supported currency code.")
                    return
                }
                var next = ledger
                next.accounts.append(Account(id: (next.accounts.map(\.id).max() ?? 0) + 1, name: name, balance: amount, currency: code))
                _ = persist(next)
            }
        } message: { Text("EGP, USD, EUR, GBP, SAR or AED") }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                pendingImport = try Ledger.decode(Data(contentsOf: url))
            } catch { fail("Choose a valid Geebak backup file.") }
        }
        .confirmationDialog("Replace accounts and transactions?", isPresented: Binding(
            get: { pendingImport != nil }, set: { if !$0 { pendingImport = nil } }
        ), titleVisibility: .visible) {
            Button("Import backup", role: .destructive) {
                if let pendingImport { _ = persist(pendingImport) }
                pendingImport = nil
            }
        }
        .fileExporter(isPresented: $exporting, document: exportFile, contentType: .json, defaultFilename: "Geebak-backup") {
            if case .failure = $0 { fail("The backup could not be exported.") }
        }
        .confirmationDialog("Erase all local data?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Erase data", role: .destructive) { _ = persist(.empty) }
        }
        .alert("Geebak", isPresented: $showError) { Button("OK") {} } message: { Text(error) }
    }

    private var accountsView: some View {
        List {
            Section("Balances by currency") {
                let totals = Dictionary(grouping: ledger.accounts, by: \.currency)
                ForEach(totals.keys.sorted(), id: \.self) { code in
                    Text((totals[code] ?? []).reduce(Decimal.zero) { $0 + $1.balance }, format: .currency(code: code)).font(.title3.bold())
                }
                if ledger.accounts.isEmpty { Text("Add an account to start tracking its balance.") }
            }
            Section("Accounts") {
                ForEach(ledger.accounts) { account in
                    LabeledContent(account.name) { Text(account.balance, format: .currency(code: account.currency)) }
                }
            }
        }
        .navigationTitle("Geebak")
        .toolbar { Button("New account", systemImage: "plus") { accountName = ""; openingBalance = "0"; currency = "EGP"; addingAccount = true } }
    }

    private func entriesView(company: Bool) -> some View {
        let entries = ledger.transactions.filter { !company || $0.reimbursable == true }.sorted { $0.timestamp > $1.timestamp }
        return List {
            if company {
                Section("Awaiting reimbursement") {
                    let pending = Dictionary(grouping: entries.filter { $0.reimbursedAt == nil }, by: \.currency)
                    ForEach(pending.keys.sorted(), id: \.self) { code in
                        Text((pending[code] ?? []).reduce(Decimal.zero) { $0 + $1.amount }, format: .currency(code: code))
                    }
                    if pending.isEmpty { Text("No outstanding expenses") }
                }
            }
            if entries.isEmpty { Text("No transactions yet").foregroundStyle(.secondary) }
            ForEach(entries) { entry in
                Button { editor = entry } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(entry.merchant ?? (entry.direction == .income ? String(localized: "Income") : String(localized: "Expense")))
                                .foregroundStyle(.primary)
                            Text(entry.date, style: .date).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(entry.signed, format: .currency(code: entry.currency)).monospacedDigit()
                            .foregroundStyle(entry.direction == .income ? Color.teal : Color.primary)
                    }
                }
            }
        }
        .navigationTitle(company ? "Company expenses" : "Transactions")
        .toolbar {
            Button("Add transaction", systemImage: "plus") {
                let account = ledger.accounts.first
                editor = Entry(id: (ledger.transactions.map(\.id).max() ?? 0) + 1, accountId: account?.id,
                               amount: 0, currency: account?.currency ?? "EGP", direction: .expense,
                               timestamp: Date.now.timeIntervalSince1970 * 1000, reimbursable: company, source: "MANUAL")
            }
        }
    }

    private var settingsView: some View {
        List {
            Section("Appearance") {
                Picker("Theme", selection: $theme) {
                    Text("System").tag("system")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
            }
            Section("Backups") {
                Button("Import accounts and transactions") { importing = true }
                Button("Export backup") {
                    do { exportFile = BackupFile(data: try JSONEncoder().encode(ledger)); exporting = true }
                    catch { fail("The backup could not be created.") }
                }
                Button("Erase data", role: .destructive) { confirmReset = true }
            }
            Section("About Geebak") {
                Text("Track accounts, transactions and company expenses. On iPhone, add entries yourself or import a Geebak backup.")
                NavigationLink("Privacy policy") {
                    ScrollView {
                        Text("Geebak stores your ledger on your device and does not send it to its developer. Exporting a backup shares the file only with the destination you choose. You can erase the ledger in Settings.")
                            .padding()
                    }.navigationTitle("Privacy policy")
                }
                Link("Online privacy policy", destination: URL(string: "https://walidmahmoud101.github.io/geebak/privacy-ios.html")!)
            }
        }
        .navigationTitle("Settings")
    }

    private func persist(_ updated: Ledger) -> Bool {
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(updated).write(to: file, options: [.atomic, .completeFileProtectionUnlessOpen])
            ledger = updated
            return true
        } catch { fail("Your changes could not be saved."); return false }
    }

    private func fail(_ message: String) { error = message; showError = true }
}

private func decimal(_ value: String) -> Decimal? {
    let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines)
        .replacingOccurrences(of: "٫", with: ".")
        .map { character in character.wholeNumberValue.map(String.init) ?? String(character) }.joined()
    let separator = Locale.current.decimalSeparator ?? "."
    let standard = normalized.contains(".") ? normalized : normalized.replacingOccurrences(of: separator, with: ".")
    guard standard.range(of: #"^-?[0-9]+(\.[0-9]+)?$"#, options: .regularExpression) != nil else { return nil }
    return Decimal(string: standard, locale: Locale(identifier: "en_US_POSIX"))
}

struct EntryEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var entry: Entry
    let accounts: [Account]
    let onSave: (Entry) -> Bool
    let onDelete: (() -> Bool)?
    @State private var amountText = ""
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                TextField("Amount", text: $amountText).keyboardType(.decimalPad)
                Picker("Direction", selection: $entry.direction) {
                    Text("Expense").tag(Direction.expense)
                    Text("Income").tag(Direction.income)
                }
                Picker("Account", selection: $entry.accountId) {
                    Text("No account").tag(nil as Int?)
                    ForEach(accounts) { account in Text(account.name).tag(Optional(account.id)) }
                }
                .onChange(of: entry.accountId) { _, id in
                    if let account = accounts.first(where: { $0.id == id }) { entry.currency = account.currency }
                }
                TextField("Description", text: Binding(get: { entry.merchant ?? "" }, set: { entry.merchant = $0 }))
                TextField("Note", text: Binding(get: { entry.note ?? "" }, set: { entry.note = $0 }))
                if entry.direction == .expense {
                    Toggle("Company expense", isOn: Binding(get: { entry.reimbursable == true }, set: { entry.reimbursable = $0 }))
                    if entry.reimbursable == true {
                        Toggle("Reimbursed", isOn: Binding(get: { entry.reimbursedAt != nil }, set: {
                            entry.reimbursedAt = $0 ? Date.now.timeIntervalSince1970 * 1000 : nil
                        }))
                    }
                }
                if onDelete != nil { Button("Delete transaction", role: .destructive) { confirmDelete = true } }
            }
            .navigationTitle("Transaction")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let amount = decimal(amountText), amount > 0 else { return }
                        entry.amount = amount
                        if entry.direction == .income { entry.reimbursable = false; entry.reimbursedAt = nil }
                        if onSave(entry) { dismiss() }
                    }.disabled((decimal(amountText) ?? 0) <= 0)
                }
            }
            .confirmationDialog("Delete transaction?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete transaction", role: .destructive) { if onDelete?() == true { dismiss() } }
            }
        }.onAppear {
            amountText = entry.amount > 0 ? NSDecimalNumber(decimal: entry.amount).stringValue : ""
        }
    }
}
