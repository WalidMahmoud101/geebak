import AppIntents
import SwiftUI
import UserNotifications

struct ImportedAlert: Codable, Identifiable {
    let id: UUID
    let text: String
    let date: Date

    private static var folder: URL { URL.applicationSupportDirectory.appending(path: "AlertInbox") }
    private var file: URL { Self.folder.appending(path: id.uuidString + ".json") }

    static func add(_ text: String) throws -> UUID {
        let alert = ImportedAlert(id: UUID(), text: text, date: .now)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(alert).write(
            to: alert.file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        return alert.id
    }

    static func load() -> [ImportedAlert] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.compactMap { url in
            guard let data = try? Data(contentsOf: url) else { return nil }
            return try? JSONDecoder().decode(ImportedAlert.self, from: data)
        }.sorted { $0.date > $1.date }
    }

    func remove() throws { try FileManager.default.removeItem(at: file) }

}

struct ImportGeebakAlertIntent: AppIntent {
    static var title: LocalizedStringResource = "Import alert into Geebak"
    static var description = IntentDescription("Save a bank message or app notification for review in Geebak.")
    static var openAppWhenRun = false
    @Parameter(title: "Alert text") var alertText: String
    @Parameter(title: "Sender or app") var sender: String?
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let response = try await ShortcutIntake.receive(alertText, sender: sender)
        return .result(dialog: response)
    }
}

enum Bell {
    static var file: String? {
        let defaults = UserDefaults.standard
        let name = defaults.string(forKey: "tone") ?? "bell"
        let level = defaults.string(forKey: "volume") ?? "60"
        guard name != "silent" else { return nil }
        return "geebak_" + name + (level == "100" ? "" : "_" + level) + ".wav"
    }
    static func notify(_ title: String, body: String) async {
        guard UserDefaults.standard.bool(forKey: "notifications") else { return }
        let content = UNMutableNotificationContent()
        content.title = L("جيبك", "Geebak") + " · " + title
        content.body = body
        if let file { content.sound = UNNotificationSound(named: .init(rawValue: file)) }
        try? await UNUserNotificationCenter.current().add(
            .init(identifier: UUID().uuidString, content: content, trigger: nil))
    }
}
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions
    {
        if UserDefaults.standard.bool(forKey: "haptic") {
            await MainActor.run { UINotificationFeedbackGenerator().notificationOccurred(.success) }
        }
        return [.banner, .list, .sound]
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        await MainActor.run { Store.shared.openInbox = true }
    }
}

enum ShortcutIntake {
    @MainActor static func receive(_ raw: String, sender: String?) async throws -> IntentDialog {
        guard !raw.clean.isEmpty else { return "No alert text was provided." }
        let text = [sender?.clean, raw.clean].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "\n")
        guard !Capture.sensitive(text) else { return "Verification codes are ignored." }
        guard text.count <= 4000 else { return "Send one alert at a time." }
        let p = Capture(text)
        guard !p.blocked else { return "No completed payment was detected." }
        let available = UIApplication.shared.isProtectedDataAvailable
        if available && Store.shared.db.prefs.disabled.contains(p.agent) { return "This source is turned off." }
        let id = try ImportedAlert.add(text)
        var title = p.heading
        var booked = false
        if available {
            let store = Store.shared
            store.drain()
            if let i = store.db.insights.first(where: { $0.dedupKey.hasSuffix(id.uuidString) }) {
                booked = i.resolved == true
                if !booked && !p.request { title = L("راجع التنبيه", "Review alert") }
            } else if !ImportedAlert.load().contains(where: { $0.id == id }) {
                return "Duplicate alert ignored."
            }
        }
        var body = sourceName(p.agent) ?? "Geebak"
        if UserDefaults.standard.bool(forKey: "showAlertAmount"), !UserDefaults.standard.bool(forKey: "hideBalances"),
            let amount = p.amount ?? p.balance
        {
            body += " · " + number(amount, p.currency)
        }
        await Bell.notify(title, body: body)
        if booked { return "Recorded in Geebak." }
        return "Alert saved for review in Geebak."
    }
}
struct GeebakBankIntent: AppIntent {
    static var title: LocalizedStringResource = "Import bank message into Geebak"
    static var openAppWhenRun = false
    @Parameter(title: "Sender or app") var sender: String
    @Parameter(title: "Alert text") var alertText: String
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let response = try await ShortcutIntake.receive(alertText, sender: sender)
        return .result(dialog: response)
    }
}
struct GeebakPaymentIntent: AppIntent {
    static var title: LocalizedStringResource = "Import InstaPay notification into Geebak"
    static var openAppWhenRun = false
    @Parameter(title: "Alert text") var alertText: String
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let response = try await ShortcutIntake.receive(alertText, sender: "InstaPay")
        return .result(dialog: response)
    }
}
