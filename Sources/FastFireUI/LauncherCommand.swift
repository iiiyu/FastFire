/// What a key press asks the launcher to do.
enum LauncherCommand: Equatable, Sendable {
    case moveUp
    case moveDown
    case activateSelected
    /// Zero-based.
    case activateRow(Int)
    case deleteSelected
    case cancel
    case leaveMode
}
