import AppKit

/// FastFire is an accessory app, so nothing gives the focus back when its last window closes.
@MainActor
enum AppFocus {
    /// Returns the focus to the previous app, unless a window such as Settings is still open.
    static func yieldIfUnused() {
        let app = NSApplication.shared
        guard app.isActive, app.modalWindow == nil, !hasOpenWindow(in: app.windows) else { return }
        app.hide(nil)
    }

    /// The launcher and the menu bar item can't become main, so they don't count.
    static func hasOpenWindow(in windows: [NSWindow]) -> Bool {
        windows.contains { $0.isVisible && $0.canBecomeMain }
    }
}
