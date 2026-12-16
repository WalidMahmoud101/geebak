import SwiftUI

struct GeebakTheme: Identifiable {
    let id: String
    let title: LocalizedStringKey
    let scheme: ColorScheme?
    let rgb: UInt32

    var tint: Color {
        Color(
            red: Double((rgb >> 16) & 255) / 255,
            green: Double((rgb >> 8) & 255) / 255,
            blue: Double(rgb & 255) / 255)
    }

    static let options: [GeebakTheme] = [
        GeebakTheme(id: "system", title: "System", scheme: nil, rgb: 0x177A5E),
        GeebakTheme(id: "light", title: "Light", scheme: .light, rgb: 0x177A5E),
        GeebakTheme(id: "dark", title: "Dark", scheme: .dark, rgb: 0x3DD6A3),
        GeebakTheme(id: "ocean_light", title: "Ocean Light", scheme: .light, rgb: 0x215C99),
        GeebakTheme(id: "ocean_dark", title: "Ocean Dark", scheme: .dark, rgb: 0x89BFFF),
        GeebakTheme(id: "teal_light", title: "Teal Light", scheme: .light, rgb: 0x126D6E),
        GeebakTheme(id: "teal_dark", title: "Teal Dark", scheme: .dark, rgb: 0x72D7D1),
        GeebakTheme(id: "jade_light", title: "Jade Light", scheme: .light, rgb: 0x246745),
        GeebakTheme(id: "jade_dark", title: "Jade Dark", scheme: .dark, rgb: 0x8CDBAE),
        GeebakTheme(id: "olive_light", title: "Olive Light", scheme: .light, rgb: 0x546524),
        GeebakTheme(id: "olive_dark", title: "Olive Dark", scheme: .dark, rgb: 0xBECF83),
        GeebakTheme(id: "amber_light", title: "Amber Light", scheme: .light, rgb: 0x8A5213),
        GeebakTheme(id: "amber_dark", title: "Amber Dark", scheme: .dark, rgb: 0xF5C47C),
        GeebakTheme(id: "copper_light", title: "Copper Light", scheme: .light, rgb: 0x934523),
        GeebakTheme(id: "copper_dark", title: "Copper Dark", scheme: .dark, rgb: 0xFFAC87),
        GeebakTheme(id: "rose_light", title: "Rose Light", scheme: .light, rgb: 0x964467),
        GeebakTheme(id: "rose_dark", title: "Rose Dark", scheme: .dark, rgb: 0xF0A3C5),
        GeebakTheme(id: "plum_light", title: "Plum Light", scheme: .light, rgb: 0x79407F),
        GeebakTheme(id: "plum_dark", title: "Plum Dark", scheme: .dark, rgb: 0xE4A8E9),
        GeebakTheme(id: "iris_light", title: "Iris Light", scheme: .light, rgb: 0x55469D),
        GeebakTheme(id: "iris_dark", title: "Iris Dark", scheme: .dark, rgb: 0xBFB2FF),
        GeebakTheme(id: "slate_light", title: "Slate Light", scheme: .light, rgb: 0x465A70),
        GeebakTheme(id: "slate_dark", title: "Slate Dark", scheme: .dark, rgb: 0xA9BED5),
        GeebakTheme(id: "berry_light", title: "Berry Light", scheme: .light, rgb: 0x983D4F),
        GeebakTheme(id: "berry_dark", title: "Berry Dark", scheme: .dark, rgb: 0xFFA3B0),
        GeebakTheme(id: "cocoa_light", title: "Cocoa Light", scheme: .light, rgb: 0x765141),
        GeebakTheme(id: "cocoa_dark", title: "Cocoa Dark", scheme: .dark, rgb: 0xD8B29D),
    ]
}

extension Color {
    static let canvas = Color(uiColor: .systemGroupedBackground)
    static let paper = Color(uiColor: .secondarySystemGroupedBackground)
    static let mintInk = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.35, green: 0.89, blue: 0.70, alpha: 1)
                : UIColor(red: 0.015, green: 0.51, blue: 0.39, alpha: 1)
        })
    static let honey = Color(red: 0.92, green: 0.62, blue: 0.11)
}
extension View {
    func card(_ space: CGFloat = 16) -> some View {
        padding(space).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.paper, in: RoundedRectangle(cornerRadius: 21, style: .continuous))
            .shadow(color: .black.opacity(0.023), radius: 5, y: 2)
    }
    func hero() -> some View {
        padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(.white)
            .background {
                ZStack {
                    LinearGradient(
                        colors: [.accentColor, Color.accentColor.opacity(0.54)], startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ).background(.black)
                    LinearGradient(
                        colors: [.black.opacity(0.05), .black.opacity(0.42)], startPoint: .topLeading,
                        endPoint: .bottomTrailing)
                    GeometryReader { g in
                        ForEach(0..<4) { i in
                            Circle().stroke(.white.opacity(0.08), lineWidth: 1.2)
                                .frame(width: CGFloat(160 + i * 39), height: CGFloat(160 + i * 39))
                                .position(x: g.size.width * 0.92, y: g.size.height * 0.05)
                        }
                    }
                }.clipShape(RoundedRectangle(cornerRadius: 27, style: .continuous))
            }.shadow(color: .black.opacity(0.08), radius: 8, y: 4)
    }
    func actionStyle() -> some View {
        buttonStyle(.borderedProminent).controlSize(.large).buttonBorderShape(.roundedRectangle(radius: 15))
    }
    func iconStyle() -> some View {
        font(.system(size: 17, weight: .medium)).frame(width: 38, height: 38).background(Color.paper, in: Circle())
    }
}
struct CanvasPage<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 13, content: content)
                .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 22).frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
        }.scrollDismissesKeyboard(.interactively).background(Color.canvas)
    }
}
struct SectionTitle<Actions: View>: View {
    let title: String
    @ViewBuilder let actions: () -> Actions
    var body: some View {
        HStack {
            Text(title).font(.headline)
            Spacer()
            actions().font(.subheadline.weight(.medium))
        }.padding(.horizontal, 3).padding(.top, 5)
    }
}
struct BadgeIcon: View {
    let icon: String
    var color: Color = .mintInk
    var body: some View {
        Image(systemName: icon).font(.system(size: 18, weight: .medium)).foregroundStyle(color)
            .frame(width: 41, height: 41).background(color.opacity(0.115), in: RoundedRectangle(cornerRadius: 14))
    }
}
struct ToolRow: View {
    let title: String
    let subtitle: String
    let icon: String
    var color: Color = .mintInk
    var body: some View {
        HStack(spacing: 12) {
            BadgeIcon(icon: icon, color: color)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.bold()).foregroundStyle(.primary)
                if !subtitle.isEmpty { Text(subtitle).font(.caption).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 3)
            Image(systemName: "chevron.forward").font(.footnote.bold()).foregroundStyle(.tertiary)
        }.contentShape(Rectangle())
    }
}
func number(_ value: Decimal, _ code: String = "EGP") -> String {
    let digits = ["EGP", "USD", "EUR", "SAR", "GBP", "AED"].contains(code) ? 2 : 8
    let format = Decimal.FormatStyle(locale: Locale(identifier: "en_US")).precision(.fractionLength(2...digits))
    return value.formatted(format) + " " + (code == "EGP" ? L("ج.م", "EGP") : code)
}
struct Money: View {
    @AppStorage("hideBalances") var hidden = false
    let value: Decimal
    var code: String
    var plus: Bool
    init(_ value: Decimal, _ code: String = "EGP", plus: Bool = false) {
        self.value = value
        self.code = code
        self.plus = plus
    }
    var body: some View {
        Text(
            verbatim: hidden ? "••••••" : "\u{2066}" + (plus && value > 0 ? "+" : "") + number(value, code) + "\u{2069}"
        )
        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.52).privacySensitive()
    }
}
// The ledger, editors, exports and invoices always retain the original amount.
struct DisplayMoney: View {
    @EnvironmentObject var store: Store
    @AppStorage("displayCode") private var target = "AUTO"
    @AppStorage("hideBalances") private var hidden = false
    let amount: Decimal
    let currency: String
    let plus: Bool
    init(_ amount: Decimal, _ currency: String = "EGP", plus: Bool = false) {
        self.amount = amount
        self.currency = currency
        self.plus = plus
    }
    var body: some View {
        if !hidden, let converted = store.db.displayEquivalent(amount, currency, target) {
            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 2) {
                    Text("≈").font(.caption)
                    Money(converted, target, plus: plus)
                }
                Money(amount, currency, plus: plus).font(.caption2).foregroundStyle(.secondary)
            }
        } else {
            Money(amount, currency, plus: plus)
        }
    }
}
struct Eye: View {
    @AppStorage("hideBalances") var hidden = false
    var body: some View {
        Button {
            hidden.toggle()
        } label: {
            Image(systemName: hidden ? "eye.slash.fill" : "eye.fill").frame(width: 38, height: 38)
        }
        .accessibilityLabel(hidden ? L("إظهار الأرصدة", "Show balances") : L("إخفاء الأرصدة", "Hide balances"))
    }
}
extension Account {
    var icon: String {
        if agentId == "instapay" { return "bolt.fill" }
        return [
            "WALLET": "iphone", "CARD": "creditcard.fill", "CRYPTO": "bitcoinsign.circle.fill", "CASH": "banknote.fill",
        ][type ?? ""] ?? "building.columns.fill"
    }
    var color: Color {
        switch agentId {
        case "vodafone_cash": return .red
        case "binance", "orange_cash": return .orange
        case "cib", "wallet_cards": return .blue
        case "instapay": return .purple
        default: return isCredit == true ? .indigo : .mintInk
        }
    }
    var status: String {
        if isCredit == true { return L("حد ائتمان متاح", "Available credit") }
        if includeInTotal == false { return L("خارج الإجمالي", "Excluded") }
        if balanceKnown == false { return L("اكتب الرصيد الحقيقي", "Confirm balance") }
        return currency + " · " + L("في إجمالي فلوسك", "Included")
    }
}
struct AccountRow: View {
    @EnvironmentObject var store: Store
    let account: Account
    var body: some View {
        HStack(spacing: 10) {
            BadgeIcon(icon: account.icon, color: account.color)
            VStack(alignment: .leading, spacing: 3) {
                Text(account.name).font(.subheadline.bold())
                Text(account.exclusion(store.db.prefs) ?? account.status).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 5)
            if account.balanceKnown == false {
                Text("—")
            } else {
                DisplayMoney(account.balance, account.currency).font(.subheadline.bold())
            }
            Image(systemName: "chevron.forward").font(.caption2.bold()).foregroundStyle(.tertiary)
        }.contentShape(Rectangle())
    }
}
struct EntryRow: View {
    let entry: Entry
    var account: Account?
    var showEquivalent = false
    var body: some View {
        let i = purposes.firstIndex(of: entry.group) ?? 5
        let icon = ["house.fill", "briefcase.fill", "car.fill", "fork.knife", "person.fill", "square.grid.2x2.fill"][i]
        let color: [Color] = [.mintInk, .blue, .orange, .pink, .indigo, .secondary]
        HStack(spacing: 10) {
            BadgeIcon(
                icon: entry.direction == .income ? "arrow.down.left" : icon,
                color: entry.direction == .income ? .mintInk : color[i])
            VStack(alignment: .leading, spacing: 3) {
                Text(entry.label).lineLimit(2).font(.subheadline.bold())
                Text(
                    [
                        T(entry.category ?? "أخرى"), account?.name,
                        entry.date.geebakDate(date: .omitted, time: .shortened),
                    ].compactMap { $0 }.joined(separator: " · ")
                )
                .font(.caption2).foregroundStyle(.secondary)
                if entry.excluded == true {
                    Text(L("خارج الإجمالي", "Excluded")).font(.caption2).foregroundStyle(.orange)
                }
            }
            Spacer(minLength: 3)
            Group {
                if showEquivalent {
                    DisplayMoney(entry.signed, entry.currency, plus: true)
                } else {
                    Money(entry.signed, entry.currency, plus: true)
                }
            }.font(.subheadline.bold())
                .foregroundStyle(entry.direction == .income ? Color.mintInk : Color.primary)
        }.contentShape(Rectangle())
    }
}
struct EmptyRow: View {
    let icon: String
    let label: String
    var body: some View {
        HStack(spacing: 12) {
            BadgeIcon(icon: icon)
            Text(label).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
struct EditBar: ToolbarContent {
    @Environment(\.dismiss) var dismiss
    var enabled: Bool = true
    var save: () -> Bool
    var body: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) { Button(L("إلغاء", "Cancel")) { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
            Button(L("حفظ", "Save")) { if save() { dismiss() } }.disabled(!enabled)
        }
    }
}
struct AmountField: View {
    let label: String
    @Binding var value: String
    var body: some View {
        HStack {
            Text(label)
            TextField("0.00", text: $value).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                .monospacedDigit()
        }
    }
}
