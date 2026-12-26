import AppKit
import CapsCanaveralCore

/// The right-click menu of one result. It keeps the entry it was opened on, so a list that changes behind it
/// does not change what the menu acts on.
@MainActor
final class ResultMenu: NSObject {
    let menu = NSMenu()
    private let actions: [ResultAction]
    private let onPick: (ResultAction) -> Void

    init(for entry: AppEntry, onPick: @escaping (ResultAction) -> Void) {
        actions = ResultAction.available(for: entry)
        self.onPick = onPick
        super.init()
        for (index, action) in actions.enumerated() {
            let item = NSMenuItem(title: action.title, action: #selector(pick(_:)), keyEquivalent: "")
            item.target = self
            item.tag = index
            menu.addItem(item)
        }
    }

    @objc private func pick(_ item: NSMenuItem) {
        onPick(actions[item.tag])
    }
}
