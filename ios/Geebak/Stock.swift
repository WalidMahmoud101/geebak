import PhotosUI
import SwiftUI
import Vision
import VisionKit

let stockGroups = Array(Set(android.catalog.keys).union(["حاجات تانية"])).sorted()
func priceDelta(_ prices: [StockPrice]) -> String {
    guard prices.count > 1, prices[1].price > 0 else { return "" }
    let diff = prices[0].price - prices[1].price
    if abs(diff) <= max(0.5, prices[1].price * 0.03) { return L("زي اللي فات", "Same price") }
    return (diff > 0 ? "+" : "") + (diff / prices[1].price * 100).rounded(1).raw + "%"
}
struct Inventory: View {
    @EnvironmentObject var store: Store
    @State var shopping = false
    @State var query = ""
    @State var category = ""
    @State var item: StockItem?
    @State var catalog = false
    @State var camera = false
    @State var photo: PhotosPickerItem?
    @State var receipt: Receipt?
    @State var busy = false
    @State var status = 0
    @State var selected = Set<Int>()
    var db: Ledger { store.db }
    var body: some View {
        let out = db.stockItems.filter(\.isOut)
        let items = db.stockItems.filter { i in
            (shopping ? i.isOut : (status == 0 || i.isOut == (status == 2)))
                && (category.isEmpty || i.category == category)
                && StockNames.matches(i.name, query, aliases: i.aliases)
        }
        let groups = Dictionary(grouping: items, by: \.category)
        CanvasPage {
            Picker("", selection: $shopping) {
                Text(L("في البيت", "At home")).tag(false)
                Text(L("قائمة الشرا", "Shopping") + " (\(out.count))").tag(true)
            }.pickerStyle(.segmented)
            HStack {
                Button {
                    camera = true
                } label: {
                    Label(L("صوّر فاتورة", "Scan receipt"), systemImage: "camera.fill")
                }.buttonStyle(.borderedProminent).disabled(!VNDocumentCameraViewController.isSupported)
                PhotosPicker(selection: $photo, matching: .images) {
                    Label(L("من الصور", "Photos"), systemImage: "photo")
                }.buttonStyle(.bordered)
                Spacer()
                Button {
                    receipt = Receipt()
                } label: {
                    Image(systemName: "doc.badge.plus").iconStyle()
                }
            }.font(.subheadline)
            if busy { ProgressView(L("براجع الفاتورة", "Reading receipt")) }
            HStack {
                Image(systemName: "magnifyingglass")
                TextField(L("دوّر أو اكتب صنف جديد", "Search or add an item"), text: $query)
            }.card(13)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    Button(L("كارفور", "Carrefour")) { catalog = true }.buttonStyle(.borderedProminent)
                    ForEach([""] + db.inventoryGroups, id: \.self) { group in
                        Button(group.isEmpty ? L("الكل", "All") : T(group)) { category = group }.buttonStyle(.bordered)
                            .tint(group == category ? .mintInk : .secondary)
                    }
                }
            }
            if !shopping {
                Picker("", selection: $status) {
                    Text(L("كل الحالات", "All")).tag(0)
                    Text(L("موجود", "In stock")).tag(1)
                    Text(L("خلصت", "Out")).tag(2)
                }.pickerStyle(.segmented)
            }
            if shopping && !out.isEmpty {
                ShoppingSummary(items: out, selected: $selected, receipt: $receipt)

                let text = out.map { "• " + StockNames.display($0.name) }.joined(separator: "\n")
                ShareLink(item: text) {
                    Label(L("شارك قائمة الشرا", "Share shopping list"), systemImage: "square.and.arrow.up")
                }
            }
            if !query.clean.isEmpty {
                StockSuggestions(query: query, category: category, shopping: shopping)
            }
            if items.isEmpty {
                Button {
                    add()
                } label: {
                    ToolRow(title: L("ضيف صنف", "Add item"), subtitle: query, icon: "plus").card()
                }.buttonStyle(.plain)
            }
            ForEach(groups.keys.sorted(), id: \.self) { k in
                Text(T(k)).font(.headline)
                ForEach(groups[k] ?? []) { i in stockRow(i) }
            }
        }.navigationTitle(L("المخزون", "Inventory")).toolbar {
            Button {
                add()
            } label: {
                Image(systemName: "plus")
            }
        }
        .sheet(item: $item) { StockEditor(item: $0) }
        .sheet(isPresented: $catalog) { Catalog(shopping: shopping) }
        .sheet(item: $receipt) { ReceiptEditor(value: $0) }
        .fullScreenCover(isPresented: $camera) {
            Scanner { images in
                camera = false
                if !images.isEmpty { read(images) }
            }.ignoresSafeArea()
        }
        .onChange(of: photo) { _, v in
            guard let v else { return }
            Task {
                if let data = try? await v.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    read([image])
                } else {
                    store.error = L("تعذر فتح الصورة", "Cannot open photo")
                }
                photo = nil
            }
        }
    }
    func stockRow(_ i: StockItem) -> some View {
        let history = db.history(i.id)
        return HStack {
            if shopping {
                Button {
                    if !selected.insert(i.id).inserted { selected.remove(i.id) }
                } label: {
                    Image(systemName: selected.contains(i.id) ? "checkmark.circle.fill" : "circle").font(.title2)
                }
            }

            VStack(alignment: .leading, spacing: 7) {
                Button {
                    item = i
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(StockNames.display(i.name)).font(.subheadline.bold())
                        if let price = history.first {
                            HStack {
                                Money(price.price)
                                Text(priceDelta(history)).foregroundStyle(.secondary)
                            }.font(.caption)
                        }
                    }
                }.buttonStyle(.plain)
                HStack {
                    Button {
                        adjust(i, -1)
                    } label: {
                        Image(systemName: "minus").frame(width: 28, height: 26)
                    }
                    Text(i.quantity?.raw ?? "—").monospacedDigit()
                    Button {
                        adjust(i, 1)
                    } label: {
                        Image(systemName: "plus").frame(width: 28, height: 26)
                    }
                }.buttonStyle(.bordered).font(.caption)
            }
            Spacer()
            Button(i.isOut ? L("اشتريت", "Bought") : L("خلصت", "Ran out")) {
                if i.isOut {
                    var copy = i
                    copy.set(1)
                    item = copy
                } else {
                    var copy = i
                    copy.set(0)
                    save(copy)
                }
            }.buttonStyle(.bordered).tint(i.isOut ? .mintInk : .red)
        }.card()
    }
    func save(_ i: StockItem) {
        store.update { $0.stockSave(i, price: nil, qty: 1, shop: "", date: .now, receipt: false) }
    }
    func adjust(_ i: StockItem, _ delta: Decimal) {
        var copy = i
        copy.set((i.quantity ?? (i.isOut ? 0 : 1)) + delta)
        save(copy)
    }
    func add() {
        item = StockItem(
            id: db.stockItems.nextID, name: query, key: query.key, category: category.isEmpty ? "المطبخ" : category,
            isOut: shopping, quantity: shopping ? 0 : 1)
    }
    func read(_ images: [UIImage]) {
        busy = true
        Task {
            let result = await Task.detached(priority: .userInitiated) { Receipt.read(images) }.value
            busy = false
            receipt = result
        }
    }
}
struct StockSuggestions: View {
    @EnvironmentObject var store: Store
    let query: String
    let category: String
    let shopping: Bool
    var body: some View {
        let existing = store.db.stockedKeys
        let suggestions = stockGroups.filter { category.isEmpty || category == $0 }.flatMap { group in
            (android.catalog[group] ?? []).filter {
                StockNames.matches($0, query) && !existing.contains($0.key)
            }.map { (name: $0, group: group) }
        }
        if !suggestions.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(L("اقتراحات من الكتالوج", "Catalogue suggestions")).font(.headline)
                ForEach(suggestions.prefix(8), id: \.name) { option in
                    Button {
                        store.update { $0.addCatalogItem(option.name, category: option.group, shopping: shopping) }
                    } label: {
                        Label(StockNames.display(option.name), systemImage: "plus.circle")
                            .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                    }
                }
            }.card()
        }
    }
}
struct Catalog: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let shopping: Bool
    @State var query = ""
    var body: some View {
        let existing = store.db.stockedKeys
        NavigationStack {
            List {
                ForEach(stockGroups, id: \.self) { k in
                    let list = (android.catalog[k] ?? []).filter {
                        StockNames.matches($0, query)
                    }
                    if !list.isEmpty {
                        Section(T(k)) {
                            ForEach(list, id: \.self) { name in
                                if existing.contains(name.key) {
                                    Label(StockNames.display(name), systemImage: "checkmark.circle.fill")
                                        .foregroundStyle(.secondary)
                                        .accessibilityLabel(StockNames.display(name) + " · " + L("مضاف", "Added"))
                                } else {
                                    Button {
                                        store.update { $0.addCatalogItem(name, category: k, shopping: shopping) }
                                    } label: {
                                        Label(StockNames.display(name), systemImage: "plus.circle")
                                    }
                                }
                            }
                        }
                    }
                }
            }.navigationTitle(L("كارفور وأصناف البيت", "Carrefour & essentials")).searchable(text: $query).toolbar {
                Button(L("تم", "Done")) { dismiss() }
            }
        }
    }
}
struct StockEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var item: StockItem
    @State var price = ""
    @State var qty = ""
    @State var shop = ""
    @State var custom = ""
    @State var confirm = false
    var body: some View {
        let other = store.db.stockMatch(item.name)
        let valid =
            !item.name.clean.isEmpty && (other == nil || other?.id == item.id) && (decimal(qty) ?? -1) >= 0
            && (price.isEmpty || (decimal(price) ?? 0) > 0)
        NavigationStack {
            Form {
                TextField(L("الصنف", "Item"), text: $item.name)
                TextField(
                    L("أسماء بديلة، كل اسم في سطر", "Aliases, one per line"), text: $item.aliases, axis: .vertical)
                Picker(L("التصنيف", "Category"), selection: $item.category) {
                    ForEach(store.db.inventoryGroups, id: \.self) { Text(T($0)).tag($0) }
                }
                TextField(L("أو اكتب تصنيف جديد", "Or enter a new category"), text: $custom)
                AmountField(label: L("الكمية", "Quantity"), value: $qty)
                AmountField(label: L("سعر الوحدة", "Unit price"), value: $price)
                TextField(L("المحل", "Store"), text: $shop)
                let prices = store.db.history(item.id)
                if let lowest = prices.map(\.price).min() {
                    LabeledContent(L("أقل سعر", "Lowest price")) { Money(lowest) }
                }
                PriceVerdict(value: price, history: prices)
                Section(L("تاريخ الأسعار", "Price history")) {
                    ForEach(store.db.history(item.id)) { p in
                        LabeledContent((p.store ?? "") + " " + dateOf(p.at).geebakDate(date: .numeric, time: .omitted))
                        {
                            Money(p.price)
                        }
                    }
                }
                if store.db.stockItems.contains(where: { $0.id == item.id }) {
                    Button(L("حذف الصنف", "Delete item"), role: .destructive) { confirm = true }
                }
            }.navigationTitle(L("تفاصيل الصنف", "Item details"))
                .toolbar {
                    EditBar(enabled: valid) {
                        if !custom.clean.isEmpty { item.category = custom.clean }
                        item.name = StockNames.canonical(item.name.clean)
                        item.key = item.name.key
                        item.set(decimal(qty) ?? 0)
                        return store.update {
                            $0.stockSave(
                                item, price: decimal(price), qty: item.quantity ?? 1, shop: shop, date: .now,
                                receipt: false)
                        }
                    }
                }.onAppear {
                    item.name = StockNames.display(item.name)
                    qty = item.quantity?.raw ?? (item.isOut ? "0" : "1")
                }
                .confirmationDialog(
                    L("حذف الصنف وأسعاره؟", "Delete item and prices?"), isPresented: $confirm, titleVisibility: .visible
                ) {
                    Button(L("حذف", "Delete"), role: .destructive) {
                        if store.update({
                            $0.stockItems.removeAll { $0.id == item.id }
                            $0.stockPrices.removeAll { $0.itemId == item.id }
                        }) {
                            dismiss()
                        }
                    }
                }
        }
    }
}
struct Scanner: UIViewControllerRepresentable {
    let done: ([UIImage]) -> Void
    class Delegate: NSObject, VNDocumentCameraViewControllerDelegate {
        let done: ([UIImage]) -> Void
        init(_ done: @escaping ([UIImage]) -> Void) { self.done = done }
        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) { done([]) }
        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            done([])
        }
        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan
        ) {
            done((0..<scan.pageCount).map { scan.imageOfPage(at: $0) })
        }
    }
    func makeCoordinator() -> Delegate { Delegate(done) }
    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let c = VNDocumentCameraViewController()
        c.delegate = context.coordinator
        return c
    }
    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}
}
struct Receipt: Identifiable {
    struct Item: Identifiable {
        let id = UUID()
        var name = ""
        var qty = "1"
        var unit = ""
        var category = "حاجات تانية"
        var total: Decimal { (decimal(qty) ?? 0) * (decimal(unit) ?? 0) }
    }
    let id = UUID()
    var shop = ""
    var date = Date.now
    var items = [Item]()
    var raw = ""
    var expected = ""
    static func read(_ images: [UIImage]) -> Receipt {
        var result = Receipt()
        for image in images {
            guard let cg = image.cgImage else { continue }
            let req = VNRecognizeTextRequest()
            req.recognitionLevel = .accurate
            let languages = (try? req.supportedRecognitionLanguages()) ?? []
            req.recognitionLanguages = [languages.first(where: { $0.hasPrefix("ar") }), "en-US"].compactMap { $0 }
            let angles: [UIImage.Orientation: CGImagePropertyOrientation] = [
                .right: .right, .left: .left, .down: .down, .up: .up, .upMirrored: .upMirrored,
                .downMirrored: .downMirrored, .leftMirrored: .leftMirrored, .rightMirrored: .rightMirrored,
            ]
            try? VNImageRequestHandler(cgImage: cg, orientation: angles[image.imageOrientation] ?? .up).perform([req])
            var lines: [[VNRecognizedTextObservation]] = []
            for block in (req.results ?? []).sorted(by: { $0.boundingBox.midY > $1.boundingBox.midY }) {
                if let previous = lines.last?.first,
                    abs(previous.boundingBox.midY - block.boundingBox.midY) < previous.boundingBox.height * 0.6
                {
                    lines[lines.count - 1].append(block)
                } else {
                    lines.append([block])
                }
            }
            for blocks in lines {
                let text = blocks.sorted { $0.boundingBox.minX < $1.boundingBox.minX }.compactMap {
                    $0.topCandidates(1).first?.string
                }.joined(separator: " ").digits
                result.raw += text + "\n"
                let price = text.groups(#"(\d+(?:[.,]\d{1,2})?)\s*(?:EGP|جنيه|ج\.م)?\s*$"#).first
                guard let price, let amount = decimal(price[1]), amount > 0 else { continue }
                var name = String(text.dropLast(price[0].count)).clean
                if name.key.matches("total|اجمالي|الاجمالى|المجموع") {
                    result.expected = amount.raw
                    continue
                }
                if name.key.matches("tax|vat|change|cash|خصم|ضريبه|الباقي") || !name.matches(#"\p{L}"#) { continue }
                var qty: Decimal = 1
                if let part = name.groups(#"(\d+(?:\.\d+)?)\s*[x×*]\s*(\d+(?:\.\d+)?)$"#).first,
                    let q = decimal(part[1]), q > 0
                {
                    name = String(name.dropLast(part[0].count)).clean
                    qty = q
                }
                let category =
                    android.hints?.first(where: { hint in hint.words.contains { name.key.contains($0.key) } })?.category
                    ?? "حاجات تانية"
                result.items.append(
                    Item(name: name, qty: qty.raw, unit: (amount / qty).rounded(4).raw, category: category))
            }
        }
        return result
    }
}
struct ReceiptEditor: View {
    @EnvironmentObject var store: Store
    @State var value: Receipt
    var body: some View {
        let total = value.items.reduce(Decimal.zero) { $0 + $1.total }
        NavigationStack {
            Form {
                Text(
                    L(
                        "راجع الأصناف والأسعار قبل الحفظ. الإضافة للمخزون فقط.",
                        "Check each item and price. Saving only updates inventory.")
                ).font(.caption)
                if value.raw.isEmpty && value.items.isEmpty {
                    Text(
                        L("أضف البنود يدويًا لو الصورة مش واضحة.", "Add items manually if recognition was unavailable."))
                }
                if !value.raw.isEmpty {
                    DisclosureGroup(L("النص المقروء", "Recognized text")) { Text(value.raw).textSelection(.enabled) }
                }
                TextField(L("المحل", "Store"), text: $value.shop)
                DatePicker(L("التاريخ", "Date"), selection: $value.date, displayedComponents: .date)
                AmountField(label: L("إجمالي الفاتورة", "Receipt total"), value: $value.expected)
                LabeledContent(L("مجموع البنود", "Calculated total")) { Money(total) }
                if let expected = decimal(value.expected), expected.rounded() != total.rounded() {
                    Text(L("المجموع مش مطابق", "Totals do not match")).foregroundStyle(.orange)
                }
                ForEach($value.items) { $i in
                    Section {
                        TextField(L("الصنف", "Item"), text: $i.name)
                        AmountField(label: L("الكمية", "Quantity"), value: $i.qty)
                        AmountField(label: L("سعر الوحدة", "Unit price"), value: $i.unit)
                        if let existing = store.db.stockMatch(i.name) {
                            PriceVerdict(value: i.unit, history: store.db.history(existing.id))
                            if let old = store.db.history(existing.id).first {
                                LabeledContent(L("آخر سعر", "Last price")) { Money(old.price) }
                            }
                        } else {
                            Picker(L("التصنيف", "Category"), selection: $i.category) {
                                ForEach(store.db.inventoryGroups, id: \.self) { Text(T($0)).tag($0) }
                            }
                        }
                        Button(L("حذف", "Remove"), role: .destructive) {
                            let id = i.id
                            value.items.removeAll { $0.id == id }
                        }
                    }
                }
                Button(L("إضافة بند", "Add line")) { value.items.append(.init()) }
            }.navigationTitle(L("راجع الفاتورة", "Review receipt")).toolbar {
                EditBar(
                    enabled: !value.items.isEmpty
                        && value.items.allSatisfy {
                            !$0.name.clean.isEmpty && (decimal($0.qty) ?? 0) > 0 && (decimal($0.unit) ?? 0) > 0
                        }
                ) {
                    store.update { v in
                        for line in value.items {
                            var item =
                                v.stockMatch(line.name)
                                ?? StockItem(
                                    id: v.stockItems.nextID, name: StockNames.canonical(line.name),
                                    key: StockNames.canonical(line.name).key,
                                    category: line.category, isOut: false)
                            let count = decimal(line.qty) ?? 1
                            item.set((item.quantity ?? 0) + count)
                            v.stockSave(
                                item, price: decimal(line.unit), qty: count, shop: value.shop, date: value.date,
                                receipt: true)
                        }
                    }
                }
            }
        }
    }
}

extension Ledger {
    var inventoryGroups: [String] { Array(Set(stockGroups + stockItems.map(\.category))).sorted() }
}
struct PriceVerdict: View {
    let value: String
    let history: [StockPrice]
    var body: some View {
        if let amount = decimal(value), amount > 0, let previous = history.first, previous.price > 0 {
            let d = amount - previous.price
            let same = abs(d) <= max(0.5, previous.price * 3 / 100)
            HStack {
                Text(same ? L("زي اللي فات", "Same price") : d > 0 ? L("أغلى", "Higher") : L("أرخص", "Lower"))
                Spacer()
                Money(d, plus: true)
                Text((d * 100 / previous.price).rounded(1).raw + "%")
            }.font(.caption.bold()).foregroundStyle(same ? Color.secondary : d > 0 ? Color.red : Color.mintInk)
        }
    }
}
struct ShoppingSummary: View {
    @EnvironmentObject var store: Store
    let items: [StockItem]
    @Binding var selected: Set<Int>
    @Binding var receipt: Receipt?
    var body: some View {
        let chosen = items.filter { selected.contains($0.id) }
        let list = chosen.isEmpty ? items : chosen
        let prices = list.compactMap { store.db.history($0.id).first?.price }
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L("تكلفة تقديرية", "Estimated cost")).bold()
                Spacer()
                Money(prices.reduce(0, +)).bold()
            }
            Text(
                L(
                    "آخر سعر لوحدة من كل صنف · \(prices.count) من \(list.count) بسعر معروف",
                    "Last unit price · \(prices.count) of \(list.count) priced")
            ).font(.caption).foregroundStyle(.secondary)
            HStack {
                Button(selected.isEmpty ? L("تحديد الكل", "Select all") : L("إلغاء التحديد", "Clear")) {
                    selected = selected.isEmpty ? Set(items.map(\.id)) : []
                }
                Spacer()
                Button(L("راجع المشتريات", "Review purchases")) {
                    var draft = Receipt()
                    draft.items = list.map { i in
                        Receipt.Item(
                            name: StockNames.display(i.name), qty: "1",
                            unit: store.db.history(i.id).first?.price.raw ?? "",
                            category: i.category)
                    }
                    receipt = draft
                    selected = []
                }.buttonStyle(.borderedProminent)
            }.font(.subheadline)
        }.card()
    }
}
