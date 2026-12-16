import AppIntents
import SwiftUI
import UserNotifications

struct ImportedAlert: Codable, Identifiable {
    let id: UUID
    let text: String
    let date: Date

    private static var folder: URL { URL.applicationSupportDirectory.appending(path: "AlertInbox") }
    private var file: URL { Self.folder.appending(path: id.uuidString + ".json") }

    static func add(_ text: String) throws {
        let alert = ImportedAlert(id: UUID(), text: text, date: .now)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(alert).write(
            to: alert.file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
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

extension Notification.Name { static let inboxChanged = Self("GeebakInboxChanged") }

struct ImportGeebakAlertIntent: AppIntent {
    static var title: LocalizedStringResource = "Import alert into Geebak"
    static var description = IntentDescription("Save a bank message or app notification for review in Geebak.")
    static var openAppWhenRun = false
    @Parameter(title: "Alert text") var alertText: String
    @Parameter(title: "Sender or app") var sender: String?
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let raw = alertText.clean
        guard !raw.isEmpty else { return .result(dialog: "No alert text was provided.") }
        let text = [sender?.clean, raw].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "\n")
        guard !Capture.sensitive(text) else { return .result(dialog: "Verification codes are ignored.") }
        try ImportedAlert.add(String(text.prefix(4000)))
        NotificationCenter.default.post(name: .inboxChanged, object: nil)
        let p = Capture(text)
        await Bell.notify(p.heading, body: sources[p.agent] ?? "Geebak")
        return .result(dialog: "Alert saved for review in Geebak.")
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
