import Foundation

#if canImport(UIKit)
    import SwiftUI
    struct ShareView: UIViewControllerRepresentable {
        let url: URL
        func makeUIViewController(context: Context) -> UIActivityViewController {
            UIActivityViewController(activityItems: [url], applicationActivities: nil)
        }
        func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
    }
#endif
struct SharedFile: Identifiable {
    var id = UUID()
    let url: URL
    static func make(
        _ name: String, _ ext: String, _ rows: [[String]], numeric: Set<Int>, subtitle: String = "",
        invoice: Bool = false
    ) throws
        -> SharedFile
    {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let safe = name.replacingOccurrences(of: "[^a-zA-Z0-9-]", with: "_", options: .regularExpression)
        let url = dir.appendingPathComponent(safe + "." + ext)
        var data = Data()
        switch ext {
        case "xlsx": data = workbook(rows, numeric: numeric, invoice: invoice)
        #if canImport(UIKit)
            case "pdf": data = pdf(name, subtitle, rows)
        #endif
        default:
            let lines = rows.map { row in
                row.enumerated().map { i, str in
                    var s = str
                    if s.clean.matches(#"^[=+\-@]"#) && !(numeric.contains(i) && decimal(s) != nil) { s = "'" + s }
                    return "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\""
                }.joined(separator: ",")
            }
            data = Data(("\u{feff}" + lines.joined(separator: "\r\n")).utf8)
        }
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        return SharedFile(url: url)
    }
    #if canImport(UIKit)
        static func pdf(_ name: String, _ subtitle: String, _ rows: [[String]]) -> Data {
            let page = CGRect(x: 0, y: 0, width: 842, height: 595)
            return UIGraphicsPDFRenderer(bounds: page).pdfData { ctx in
                let ink = UIColor(red: 0.035, green: 0.31, blue: 0.25, alpha: 1)
                func label(
                    _ str: String, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ size: CGFloat, _ bold: Bool,
                    _ color: UIColor, _ h: CGFloat = 32
                ) {
                    let p = NSMutableParagraphStyle()
                    p.alignment = arabic ? .right : .left
                    p.lineBreakMode = .byTruncatingTail
                    let font = UIFont.systemFont(ofSize: size, weight: bold ? .bold : .regular)
                    (str as NSString).draw(
                        with: CGRect(x: x, y: y, width: w, height: h),
                        options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
                        attributes: [.font: font, .foregroundColor: color, .paragraphStyle: p], context: nil)
                }
                let all = Array(rows.dropFirst())
                for start in stride(from: 0, to: max(all.count, 1), by: 12) {
                    ctx.beginPage()
                    label(L("جيبك", "Geebak") + "   ·   " + name, 28, 19, 786, 21, true, ink)
                    label(subtitle, 28, 52, 786, 11, false, .darkGray)
                    let batch = [rows[0]] + Array(all.dropFirst(start).prefix(12))
                    for (i, row) in batch.enumerated() {
                        let y = CGFloat(82 + i * 36)
                        (i == 0 ? ink : (i % 2 == 1 ? UIColor(white: 0.96, alpha: 1) : .white)).setFill()
                        UIRectFill(CGRect(x: 28, y: y, width: 786, height: 36))
                        let width = 786 / CGFloat(row.count)
                        for (j, item) in row.enumerated() {
                            let col = arabic ? row.count - 1 - j : j
                            label(
                                item, 34 + CGFloat(col) * width, y + 5, width - 12, 10.5, i == 0,
                                i == 0 ? .white : .black, 28)
                        }
                    }
                    label(
                        "Geebak     ·     \(start/12 + 1) / \((max(1,all.count)+11)/12)", 28, 564, 786, 10, false, .gray
                    )
                }
            }
        }
    #endif
    static func workbook(_ rows: [[String]], numeric: Set<Int>, invoice: Bool = false) -> Data {
        let ns = "http://schemas.openxmlformats.org"
        let rel = ns + "/officeDocument/2006/relationships"
        let sheetNS = ns + "/spreadsheetml/2006/main"
        func relation(_ type: String, _ file: String) -> String {
            "<Relationships xmlns=\"\(ns)/package/2006/relationships\"><Relationship Id=\"rId1\" Type=\"\(rel)/\(type)\" Target=\"\(file)\"/></Relationships>"
        }
        var xml =
            "<worksheet xmlns=\"\(sheetNS)\"><sheetViews><sheetView workbookViewId=\"0\" rightToLeft=\"\(arabic ? 1:0)\"/></sheetViews><cols><col min=\"1\" max=\"12\" width=\"24\" customWidth=\"1\"/></cols><sheetData>"
        for (r, row) in rows.enumerated() {
            xml += "<row r=\"\(r+1)\">"
            for (col, str) in row.enumerated() {
                if numeric.contains(col), let value = decimal(str) {
                    if invoice && col == 4 && r == rows.count - 1 && r > 1 {
                        xml += "<c><f>SUM(E2:E\(r))</f><v>\(value.raw)</v></c>"
                    } else {
                        xml += "<c><v>\(value.raw)</v></c>"
                    }
                } else {
                    let safe = str.replacingOccurrences(
                        of: #"[\x00-\x08\x0b\x0c\x0e-\x1f]"#, with: "", options: .regularExpression
                    )
                    .replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
                    .replacingOccurrences(of: ">", with: "&gt;")
                    xml += "<c t=\"inlineStr\"><is><t xml:space=\"preserve\">\(safe)</t></is></c>"
                }
            }
            xml += "</row>"
        }
        xml += "</sheetData></worksheet>"
        let types =
            "<Types xmlns=\"\(ns)/package/2006/content-types\"><Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Override PartName=\"/xl/workbook.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml\"/><Override PartName=\"/xl/worksheets/sheet1.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/></Types>"
        let book =
            "<workbook xmlns=\"\(sheetNS)\" xmlns:r=\"\(rel)\"><sheets><sheet name=\"Geebak\" sheetId=\"1\" r:id=\"rId1\"/></sheets></workbook>"
        return zip([
            ("[Content_Types].xml", types), ("_rels/.rels", relation("officeDocument", "xl/workbook.xml")),
            ("xl/workbook.xml", book), ("xl/_rels/workbook.xml.rels", relation("worksheet", "worksheets/sheet1.xml")),
            ("xl/worksheets/sheet1.xml", xml),
        ])
    }

    // ZIP method 0 keeps the worksheet portable without a third-party dependency.
    private static func zip(_ files: [(String, String)]) -> Data {
        func u16(_ n: Int) -> Data { withUnsafeBytes(of: UInt16(n).littleEndian) { Data($0) } }
        func u32(_ n: Int) -> Data { withUnsafeBytes(of: UInt32(n).littleEndian) { Data($0) } }
        var output = Data()
        var directory = Data()
        for (path, xml) in files {
            let data = Data(xml.utf8)
            let name = Data(path.utf8)
            let offset = output.count
            var crc: UInt32 = 0xffff_ffff
            for byte in data {
                crc ^= UInt32(byte)
                for _ in 0..<8 { crc = (crc >> 1) ^ ((crc & 1) == 1 ? 0xedb8_8320 : 0) }
            }
            var header = u16(20) + u16(0) + u16(0) + u16(0) + u16(33)
            header += u32(Int(~crc)) + u32(data.count) + u32(data.count) + u16(name.count) + u16(0)
            output += u32(0x0403_4b50) + header + name + data
            directory += u32(0x0201_4b50) + u16(20) + header + Data(count: 10) + u32(offset) + name
        }
        let offset = output.count
        output += directory
        output += u32(0x0605_4b50) + u32(0) + u16(files.count) + u16(files.count)
        output += u32(directory.count) + u32(offset) + u16(0)
        return output
    }
}
