import AppKit
import CapsCanaveralCore

/// One line of the result list: icon, name, and the folder it lives in.
final class ResultRowView: FlippedView {
    private let iconView = NSImageView()
    private let nameLabel = NSTextField(labelWithString: "")
    private let folderLabel = NSTextField(labelWithString: "")
    var onClick: (() -> Void)?
    /// Right click, or click with Control held.
    var onMenu: ((NSEvent) -> Void)?

    var isSelected = false {
        didSet { updateColors() }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 8
        nameLabel.font = .systemFont(ofSize: 16, weight: .regular)
        nameLabel.lineBreakMode = .byTruncatingTail
        folderLabel.font = .systemFont(ofSize: 11)
        folderLabel.lineBreakMode = .byTruncatingMiddle
        folderLabel.alignment = .right
        [iconView, nameLabel, folderLabel].forEach(addSubview)
        updateColors()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func show(_ app: AppEntry) {
        iconView.image = NSWorkspace.shared.icon(forFile: app.path)
        nameLabel.stringValue = app.name
        let folder = (app.path as NSString).deletingLastPathComponent
        folderLabel.stringValue = app.detail ?? (folder as NSString).abbreviatingWithTildeInPath
        needsLayout = true
    }

    override func layout() {
        super.layout()
        let height = bounds.height
        let iconSize: CGFloat = 28
        iconView.frame = NSRect(x: 10, y: (height - iconSize) / 2, width: iconSize, height: iconSize)
        let folderWidth = min(220, bounds.width * 0.35)
        folderLabel.frame = NSRect(x: bounds.width - folderWidth - 12, y: (height - 14) / 2, width: folderWidth, height: 14)
        let nameX = iconView.frame.maxX + 10
        nameLabel.frame = NSRect(x: nameX, y: (height - 20) / 2, width: folderLabel.frame.minX - nameX - 8, height: 20)
    }

    override func mouseDown(with event: NSEvent) {
        event.modifierFlags.contains(.control) ? onMenu?(event) : onClick?()
    }

    override func rightMouseDown(with event: NSEvent) {
        onMenu?(event)
    }

    /// The icon and the labels would otherwise take the clicks on them.
    override func hitTest(_ point: NSPoint) -> NSView? {
        super.hitTest(point) == nil ? nil : self
    }

    private func updateColors() {
        layer?.backgroundColor = isSelected ? NSColor.controlAccentColor.cgColor : NSColor.clear.cgColor
        nameLabel.textColor = isSelected ? .white : .labelColor
        folderLabel.textColor = isSelected ? NSColor.white.withAlphaComponent(0.75) : .tertiaryLabelColor
    }
}
