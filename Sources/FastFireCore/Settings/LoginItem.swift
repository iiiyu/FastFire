import ServiceManagement

/// Whether FastFire opens when the user logs in.
@MainActor
public protocol LoginItem: AnyObject {
    var isEnabled: Bool { get }
    /// The user turned it off in System Settings and has to allow it there again.
    var needsApproval: Bool { get }
    func setEnabled(_ isEnabled: Bool) throws
    func openSystemSettings()
}

public final class SystemLoginItem: LoginItem {
    public init() {}

    public var isEnabled: Bool { SMAppService.mainApp.status == .enabled }
    public var needsApproval: Bool { SMAppService.mainApp.status == .requiresApproval }

    public func setEnabled(_ isEnabled: Bool) throws {
        if isEnabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }

    public func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
