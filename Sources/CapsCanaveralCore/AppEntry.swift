/// One thing the launcher can open: an application, or a System Settings pane.
public struct AppEntry: Hashable, Sendable {
    /// The name shown in the list (Finder's display name, localized).
    public let name: String
    /// Path of the bundle on disk (.app, or a settings pane's .appex): gives the icon and is the key in the
    /// learned picks.
    public let path: String
    /// Other names the entry answers to (e.g. the bundle file name when the display name is localized).
    public let aliases: [String]
    /// Address to open in place of the bundle at `path` (a settings pane); nil for an app.
    public let openURL: String?
    /// Shown at the right of the row in place of the folder (e.g. "System Settings"); nil for an app.
    public let detail: String?

    public init(name: String, path: String, aliases: [String] = [], openURL: String? = nil, detail: String? = nil) {
        self.name = name
        self.path = path
        self.aliases = aliases.filter { $0 != name }
        self.openURL = openURL
        self.detail = detail
    }

    /// Every name the matcher tries, display name first.
    public var searchNames: [String] { [name] + aliases }
}
