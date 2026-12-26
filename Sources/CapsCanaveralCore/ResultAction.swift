/// What the right-click menu of a result offers, in the order shown.
public enum ResultAction: CaseIterable, Sendable {
    case open, showInFinder, copyPath

    public var title: String {
        switch self {
        case .open: "Open"
        case .showInFinder: "Show in Finder"
        case .copyPath: "Copy Path"
        }
    }

    /// A settings pane is only opened: its bundle is a system file, not something to look for in Finder.
    public static func available(for entry: AppEntry) -> [ResultAction] {
        entry.openURL == nil ? allCases : [.open]
    }
}
