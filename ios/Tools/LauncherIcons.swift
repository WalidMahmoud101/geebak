import AppKit

let variants = [
    "Ocean": 0x19476C, "Slate": 0x394653, "Plum": 0x593B60, "Copper": 0x874627, "Olive": 0x48562E, "Midnight": 0x222B46,
]
for (name, rgb) in variants {
    let folder = URL(fileURLWithPath: "ios/Geebak/Assets.xcassets/").appendingPathComponent(name + ".appiconset")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let manifest = try Data(
        contentsOf: folder.deletingLastPathComponent().appendingPathComponent("AppIcon.appiconset/Contents.json"))
    try manifest.write(to: folder.appendingPathComponent("Contents.json"))
    let n = 1024
    let ctx = CGContext(
        data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.setFillColor(
        red: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255, blue: CGFloat(rgb & 255) / 255, alpha: 1)
    ctx.fill(CGRect(x: 0, y: 0, width: n, height: n))
    ctx.translateBy(x: 0, y: 1024)
    ctx.scaleBy(x: 1024 / 108, y: -1024 / 108)
    ctx.move(to: CGPoint(x: 38, y: 29))
    ctx.addLine(to: CGPoint(x: 68, y: 29))
    ctx.addQuadCurve(to: CGPoint(x: 72, y: 37), control: CGPoint(x: 78, y: 29))
    ctx.addCurve(to: CGPoint(x: 34, y: 69), control1: CGPoint(x: 60, y: 45), control2: CGPoint(x: 30, y: 53))
    ctx.addCurve(to: CGPoint(x: 76, y: 71), control1: CGPoint(x: 37, y: 81), control2: CGPoint(x: 60, y: 83))
    ctx.setStrokeColor(red: 1, green: 0.965, blue: 0.902, alpha: 1)
    ctx.setLineWidth(9)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.strokePath()
    ctx.setFillColor(red: 0.957, green: 0.718, blue: 0.251, alpha: 1)
    ctx.fillEllipse(in: CGRect(x: 46.5, y: 48.5, width: 17, height: 17))
    let png = NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
    try png.write(to: folder.appendingPathComponent("Geebak.png"))

}
