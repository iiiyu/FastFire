import AppKit
import FastFireCore

@MainActor
final class IconProvider {
    private let fileIcons = NSCache<NSURL, NSImage>()

    init() {
        fileIcons.countLimit = 500
    }

    func image(for icon: ResultIcon) -> NSImage? {
        switch icon {
        case .file(let url): fileIcon(at: url)
        case .symbol(let name): Self.symbol(named: name) ?? Self.symbol(named: "questionmark.app")
        }
    }

    private func fileIcon(at url: URL) -> NSImage {
        if let cached = fileIcons.object(forKey: url as NSURL) { return cached }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        fileIcons.setObject(icon, forKey: url as NSURL)
        return icon
    }

    private static func symbol(named name: String) -> NSImage? {
        NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 20, weight: .regular))
    }
}
