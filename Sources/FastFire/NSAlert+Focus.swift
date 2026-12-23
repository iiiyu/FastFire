import AppKit

extension NSAlert {
    /// Shows the alert in front of other apps and then gives the focus back. FastFire has no
    /// other windows, so staying active would leave the user's typing without a target.
    @discardableResult
    func runInFront() -> NSApplication.ModalResponse {
        NSApp.activate()
        defer { NSApp.hide(nil) }
        return runModal()
    }
}
