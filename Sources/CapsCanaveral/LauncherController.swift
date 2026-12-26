import AppKit
import CapsCanaveralCore

/// The Spotlight-like window: a text field and the ranked list below it. The first row (the remembered pick
/// when there is one) is always pre-selected.
@MainActor
final class LauncherController: NSObject, NSTextFieldDelegate, NSWindowDelegate {
    private enum Layout {
        static let width: CGFloat = 680
        static let fieldHeight: CGFloat = 60
        static let rowHeight: CGFloat = 44
        static let maxRows = 8
        static let inset: CGFloat = 8
        static let cornerRadius: CGFloat = 16
        static let topFraction: CGFloat = 0.22
    }

    private let panel = LauncherPanel()
    private let field = NSTextField()
    private let separator = NSBox()
    private let rows: [ResultRowView]
    private var results: [AppEntry] = []
    private var selection = 0
    private var isMenuOpen = false

    /// Current app list and memory, read on every keystroke.
    var apps: () -> [AppEntry] = { [] }
    var memory: () -> PickMemory = { PickMemory() }
    /// Called when the User opens an app; the String is what they had typed.
    var onOpen: (AppEntry, String) -> Void = { _, _ in }

    override init() {
        rows = (0 ..< Layout.maxRows).map { _ in ResultRowView(frame: .zero) }
        super.init()
        buildContent()
        panel.delegate = self
    }

    var isVisible: Bool { panel.isVisible }

    func toggle() {
        isVisible ? hide() : show()
    }

    func show() {
        field.stringValue = ""
        refresh()
        position()
        panel.makeKeyAndOrderFront(nil)
        panel.makeFirstResponder(field)
    }

    func hide() {
        panel.orderOut(nil)
    }

    /// Opens the selected result when something was typed and matched (fast mode, on Caps Lock release).
    /// Returns false, leaving the launcher open, when there is nothing to open yet.
    @discardableResult
    func openSelectionIfTyped() -> Bool {
        guard isVisible, !isMenuOpen, !field.stringValue.trimmingCharacters(in: .whitespaces).isEmpty,
              results.indices.contains(selection)
        else { return false }
        open(at: selection)
        return true
    }

    /// Re-ranks with the latest app list (after a rescan) while the panel is open.
    func refreshIfVisible() {
        guard isVisible else { return }
        let selectedPath = results.indices.contains(selection) ? results[selection].path : nil
        refresh()
        if let selectedPath, let index = results.firstIndex(where: { $0.path == selectedPath }) {
            selection = index
            updateSelection()
        }
    }

    // MARK: - Building

    private func buildContent() {
        let background = NSVisualEffectView()
        background.material = .popover
        background.state = .active
        background.blendingMode = .behindWindow
        // The mask (not a layer corner radius) is what clips a behind-window blur and gives the window, and
        // so its shadow, the rounded shape; a layer radius leaves square, lighter corners.
        background.maskImage = Self.roundedMask(radius: Layout.cornerRadius)

        let content = FlippedView()
        content.autoresizingMask = [.width, .height]
        background.addSubview(content)

        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 26, weight: .light)
        field.placeholderString = "Launch an app"
        field.cell?.usesSingleLineMode = true
        field.cell?.lineBreakMode = .byClipping
        field.delegate = self

        separator.boxType = .separator

        content.addSubview(field)
        content.addSubview(separator)
        for (index, row) in rows.enumerated() {
            row.onClick = { [weak self] in self?.open(at: index) }
            row.onMenu = { [weak self] event in self?.showMenu(at: index, for: event) }
            content.addSubview(row)
        }
        panel.contentView = background
    }

    // MARK: - Results

    private func refresh() {
        results = Ranker.rank(query: field.stringValue, apps: apps(), memory: memory(), limit: Layout.maxRows)
        selection = 0
        for (index, row) in rows.enumerated() {
            row.isHidden = index >= results.count
            if index < results.count { row.show(results[index]) }
        }
        updateSelection()
        layoutContent()
    }

    private func updateSelection() {
        for (index, row) in rows.enumerated() {
            row.isSelected = index == selection && index < results.count
        }
    }

    private func moveSelection(by delta: Int) {
        guard !results.isEmpty else { return }
        selection = (selection + delta + results.count) % results.count
        updateSelection()
    }

    private func open(at index: Int) {
        guard results.indices.contains(index) else { return }
        open(results[index])
    }

    private func open(_ app: AppEntry) {
        let typed = field.stringValue
        hide()
        onOpen(app, typed)
    }

    // MARK: - Right-click menu

    private func showMenu(at index: Int, for event: NSEvent) {
        guard results.indices.contains(index) else { return }
        selection = index
        updateSelection()
        let app = results[index]
        let resultMenu = ResultMenu(for: app) { [weak self] action in self?.perform(action, on: app) }
        isMenuOpen = true
        defer { isMenuOpen = false }
        // Returns once the menu is closed, so `resultMenu` lives as long as its items need it.
        withExtendedLifetime(resultMenu) {
            NSMenu.popUpContextMenu(resultMenu.menu, with: event, for: rows[index])
        }
    }

    private func perform(_ action: ResultAction, on app: AppEntry) {
        switch action {
        case .open:
            open(app)
        case .showInFinder:
            hide()
            NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: app.path)])
        case .copyPath:
            hide()
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(app.path, forType: .string)
        }
    }

    // MARK: - Layout

    private func contentHeight() -> CGFloat {
        guard !results.isEmpty else { return Layout.fieldHeight }
        return Layout.fieldHeight + 1 + Layout.inset * 2 + CGFloat(results.count) * Layout.rowHeight
    }

    private func layoutContent() {
        let height = contentHeight()
        let top = panel.isVisible ? panel.frame.maxY : nil
        var frame = panel.frame
        frame.size = NSSize(width: Layout.width, height: height)
        if let top { frame.origin.y = top - height }
        panel.setFrame(frame, display: true)
        panel.invalidateShadow()

        let fieldTextHeight: CGFloat = 34
        field.frame = NSRect(
            x: 18, y: (Layout.fieldHeight - fieldTextHeight) / 2,
            width: Layout.width - 36, height: fieldTextHeight
        )
        separator.isHidden = results.isEmpty
        separator.frame = NSRect(x: 0, y: Layout.fieldHeight, width: Layout.width, height: 1)
        for (index, row) in rows.enumerated() {
            row.frame = NSRect(
                x: Layout.inset,
                y: Layout.fieldHeight + 1 + Layout.inset + CGFloat(index) * Layout.rowHeight,
                width: Layout.width - Layout.inset * 2,
                height: Layout.rowHeight
            )
        }
    }

    /// A rounded rectangle that stretches from its centre, so one small image masks any window size.
    private static func roundedMask(radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }

    /// Centered on the screen under the mouse, in its upper part, like Spotlight.
    private func position() {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main
        else { return }
        let visible = screen.visibleFrame
        let height = contentHeight()
        let top = visible.maxY - visible.height * Layout.topFraction
        panel.setFrame(
            NSRect(x: visible.midX - Layout.width / 2, y: top - height, width: Layout.width, height: height),
            display: false
        )
    }

    // MARK: - NSTextFieldDelegate

    func controlTextDidChange(_ notification: Notification) {
        refresh()
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.moveDown(_:)), #selector(NSResponder.insertTab(_:)):
            moveSelection(by: 1)
        case #selector(NSResponder.moveUp(_:)), #selector(NSResponder.insertBacktab(_:)):
            moveSelection(by: -1)
        case #selector(NSResponder.insertNewline(_:)):
            open(at: selection)
        case #selector(NSResponder.cancelOperation(_:)):
            hide()
        default:
            return false
        }
        return true
    }

    // MARK: - NSWindowDelegate

    func windowDidResignKey(_ notification: Notification) {
        hide()
    }
}
