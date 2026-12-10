/// One launchable application.
public struct AppEntry: Hashable, Sendable {
    /// The name shown in the list (Finder's display name, localized).
    public let name: String
    /// Path of the .app bundle, used to open it and as the key in the learned picks.
    public let path: String
    /// Other names the app answers to (e.g. the bundle file name when the display name is localized).
    public let aliases: [String]

    public init(name: String, path: String, aliases: [String] = []) {
        self.name = name
        self.path = path
        self.aliases = aliases.filter { $0 != name }
    }

    /// Every name the matcher tries, display name first.
    public var searchNames: [String] { [name] + aliases }
}
