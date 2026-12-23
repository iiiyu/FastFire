// Draws the app icon and writes an .iconset folder: swift make-icon.swift <output.iconset>
import AppKit

func drawIcon(pixels: Int) -> Data? {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ) else { return nil }
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)

    let size = CGFloat(pixels)
    let tile = NSRect(x: 0, y: 0, width: size, height: size).insetBy(dx: size * 0.1, dy: size * 0.1)
    let shape = NSBezierPath(roundedRect: tile, xRadius: size * 0.18, yRadius: size * 0.18)
    NSGradient(
        starting: NSColor(srgbRed: 1.0, green: 0.62, blue: 0.16, alpha: 1),
        ending: NSColor(srgbRed: 0.90, green: 0.20, blue: 0.16, alpha: 1)
    )?.draw(in: shape, angle: -90)

    let configuration = NSImage.SymbolConfiguration(pointSize: size * 0.46, weight: .semibold)
        .applying(.init(paletteColors: [.white]))
    if let flame = NSImage(systemSymbolName: "flame.fill", accessibilityDescription: nil)?
        .withSymbolConfiguration(configuration) {
        flame.draw(in: NSRect(
            x: (size - flame.size.width) / 2, y: (size - flame.size.height) / 2,
            width: flame.size.width, height: flame.size.height
        ))
    }
    return bitmap.representation(using: .png, properties: [:])
}

guard CommandLine.arguments.count == 2 else { fatalError("usage: make-icon.swift <output.iconset>") }
let folder = URL(filePath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try drawIcon(pixels: points * scale)?.write(to: folder.appending(path: name))
    }
}
