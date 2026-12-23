import AppKit

final class AboutPane: NSViewController {
    private static let repository = URL(string: "https://github.com/iiiyu/FastFire")

    override func loadView() {
        let icon = NSImageView(image: NSApplication.shared.applicationIconImage)
        icon.setAccessibilityElement(false)
        let name = NSTextField(labelWithString: "FastFire")
        name.font = .systemFont(ofSize: 22, weight: .semibold)
        let link = NSButton(title: "View on GitHub", target: self, action: #selector(openRepository))
        let stack = NSStackView(views: [
            icon, name,
            SettingsForm.makeCaption(Self.versionText(info: Bundle.main.infoDictionary ?? [:])),
            SettingsForm.makeCaption("Open source under the MIT License."),
            link,
        ])
        stack.orientation = .vertical
        stack.spacing = 8
        stack.setCustomSpacing(16, after: stack.views[3])
        stack.translatesAutoresizingMaskIntoConstraints = false
        view = NSView(frame: NSRect(origin: .zero, size: SettingsForm.paneSize))
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 96),
            icon.heightAnchor.constraint(equalToConstant: 96),
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            view.widthAnchor.constraint(equalToConstant: SettingsForm.paneSize.width),
            view.heightAnchor.constraint(equalToConstant: SettingsForm.paneSize.height),
        ])
    }

    static func versionText(info: [String: Any]) -> String {
        guard let version = info["CFBundleShortVersionString"] as? String else { return "Development build" }
        guard let build = info["CFBundleVersion"] as? String else { return "Version \(version)" }
        return "Version \(version) (\(build))"
    }

    @objc private func openRepository() {
        if let url = Self.repository { NSWorkspace.shared.open(url) }
    }
}
