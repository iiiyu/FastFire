import AppKit
import FastFireCore

/// Shows and hides the launcher and connects its views to the view model.
@MainActor
public final class LauncherPanelController: NSObject {
    public private(set) var isVisible = false
    /// Called once the panel has the keyboard, shortly after `show` returns.
    public var onShow: (() -> Void)?
    /// Called just before the panel gives the keyboard back.
    public var onHide: (() -> Void)?

    let viewModel: LauncherViewModel
    let contentView = LauncherContentView()
    let panel: LauncherPanel
    private let position: PanelPositionPreference
    private let dragger: PanelDragger

    public init(
        searcher: any Searching, performer: any ActionPerforming, position: PanelPositionPreference
    ) {
        viewModel = LauncherViewModel(searcher: searcher, performer: performer)
        panel = LauncherPanel(contentView: contentView)
        self.position = position
        dragger = PanelDragger(panel: panel, preference: position, screenAt: Self.screen)
        super.init()
        connectViewModel()
        connectViews()
    }

    public func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    /// Shows the launcher with an empty query, on the screen with the mouse pointer.
    public func show(mode: LauncherMode = .root) {
        // An open alert would keep the panel from receiving any input.
        guard NSApplication.shared.modalWindow == nil else { return }
        viewModel.enter(mode)
        if !isVisible {
            isVisible = true
            // Undoes `AppFocus.yieldIfUnused`; a hidden app can't show windows.
            if NSApplication.shared.isHidden { NSApplication.shared.unhideWithoutActivation() }
            moveToActiveScreen()
            fadeIn()
        }
        panel.makeKeyAndOrderFront(nil)
        contentView.searchBar.focus()
    }

    public func hide() {
        // Ordering out resigns key, which leads back here.
        guard isVisible else { return }
        isVisible = false
        onHide?()
        panel.orderOut(nil)
        // Ends any unfinished input method composition.
        panel.makeFirstResponder(nil)
        // The shortcut doesn't activate FastFire, but opening it from Finder does.
        AppFocus.yieldIfUnused()
    }

    /// Call when the underlying data changed. Keeps the query and, if possible, the selection.
    public func reload() {
        // Showing queries anyway.
        guard isVisible else { return }
        viewModel.refresh()
    }

    // MARK: Wiring

    private func connectViewModel() {
        viewModel.onChange = { [weak self] change in self?.render(change) }
        viewModel.onDismiss = { [weak self] in self?.hide() }
    }

    private func connectViews() {
        panel.delegate = self
        panel.onKeyEquivalent = { [weak self] stroke in self?.handle(stroke) ?? false }
        panel.onMouseDown = { [weak self] event in self?.drag(from: event) ?? false }
        panel.onUndoOrRedo = { [weak self] in self?.adoptTypedQuery() }
        contentView.searchBar.field.delegate = self
        contentView.list.onSelect = { [weak self] index in self?.viewModel.select(index) }
        contentView.list.onActivate = { [weak self] index in self?.viewModel.activate(at: index) }
        contentView.preview.textView.onKeyDown = { [weak self] event in self?.redirectToSearchField(event) }
        contentView.preview.textView.onPaste = { [weak self] in self?.pasteIntoSearchField() }
    }

    private func render(_ change: LauncherViewModel.Change) {
        let isPreviewFocused = panel.firstResponder === contentView.preview.textView
        contentView.render(viewModel, change: change)
        // Hiding the focused view would leave the keyboard without a target.
        if isPreviewFocused, contentView.preview.isHidden { contentView.searchBar.focus() }
        resizePanel()
        announceSelection()
    }

    /// The focus stays in the search field, so VoiceOver wouldn't notice the selection otherwise.
    private func announceSelection() {
        guard isVisible, NSWorkspace.shared.isVoiceOverEnabled,
              let result = viewModel.selectedResult else { return }
        NSAccessibility.post(element: panel, notification: .announcementRequested, userInfo: [
            .announcement: result.spokenDescription,
            .priority: NSAccessibilityPriorityLevel.medium.rawValue,
        ])
    }

    // MARK: Keyboard

    private var keyContext: KeyMapper.Context {
        KeyMapper.Context(
            mode: viewModel.mode,
            isQueryEmpty: viewModel.query.isEmpty,
            canDelete: viewModel.canDeleteSelected,
            hasMarkedText: panel.isComposingText
        )
    }

    private func handle(_ stroke: KeyStroke) -> Bool {
        guard let command = KeyMapper.command(for: stroke, in: keyContext) else { return false }
        viewModel.perform(command)
        return true
    }

    private func adoptTypedQuery() {
        viewModel.setQuery(contentView.searchBar.field.stringValue)
    }

    private func redirectToSearchField(_ event: NSEvent) {
        contentView.searchBar.focus()
        panel.firstResponder?.keyDown(with: event)
    }

    private func pasteIntoSearchField() {
        contentView.searchBar.focus()
        panel.firstResponder?.tryToPerform(#selector(NSText.paste(_:)), with: nil)
    }

    // MARK: Window

    private static func screen(at point: CGPoint) -> PanelDragger.Screen? {
        let screens = NSScreen.screens
        let index = PanelPlacement.screenIndex(containing: point, in: screens.map(\.frame))
        guard let screen = index.map({ screens[$0] }) ?? NSScreen.main else { return nil }
        return .init(frame: screen.frame, visibleFrame: screen.visibleFrame)
    }

    private func drag(from event: NSEvent) -> Bool {
        let point = contentView.convert(event.locationInWindow, from: nil)
        guard !panel.isComposingText, contentView.isDragHandle(point) else { return false }
        // As a click there would, for example after using the preview.
        contentView.searchBar.focus()
        dragger.track()
        return true
    }

    private func moveToActiveScreen() {
        guard let screen = Self.screen(at: NSEvent.mouseLocation) else { return }
        let size = contentView.launcherLayout.size
        let maxSize = CGSize(width: size.width, height: LauncherLayout.maxHeight)
        let topLeft = PanelPlacement.topLeft(for: position.position, maxSize: maxSize, in: screen.visibleFrame)
        panel.setFrame(PanelPlacement.frame(topLeft: topLeft, size: size), display: true)
    }

    private func resizePanel() {
        let size = contentView.launcherLayout.size
        guard size != panel.frame.size else { return }
        let topLeft = CGPoint(x: panel.frame.minX, y: panel.frame.maxY)
        panel.setFrame(PanelPlacement.frame(topLeft: topLeft, size: size), display: true)
        panel.invalidateShadow()
    }

    private func fadeIn() {
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            panel.alphaValue = 1
            return
        }
        panel.alphaValue = 0
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.08
            panel.animator().alphaValue = 1
        }
    }
}

extension LauncherPanelController: NSWindowDelegate {
    public func windowDidBecomeKey(_ notification: Notification) {
        // The search field gets the focus only after this, and macOS can keep an input source per
        // focused field. Changing it any earlier may not last, or affect the previous app instead.
        DispatchQueue.main.async { [weak self] in
            guard let self, isVisible else { return }
            onShow?()
        }
    }

    public func windowDidResignKey(_ notification: Notification) {
        hide()
    }
}

extension LauncherPanelController: NSTextFieldDelegate {
    public func controlTextDidChange(_ notification: Notification) {
        adoptTypedQuery()
    }

    public func control(
        _ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector
    ) -> Bool {
        var context = keyContext
        context.hasMarkedText = textView.hasMarkedText()
        if let command = KeyMapper.command(for: commandSelector, in: context) {
            viewModel.perform(command)
            return true
        }
        return Self.keepsFocus(commandSelector) && !context.hasMarkedText
    }

    /// Tab has nowhere useful to go, as every other view hands its keys to the search field.
    private static func keepsFocus(_ selector: Selector) -> Bool {
        selector == #selector(NSResponder.insertTab(_:)) || selector == #selector(NSResponder.insertBacktab(_:))
    }
}
