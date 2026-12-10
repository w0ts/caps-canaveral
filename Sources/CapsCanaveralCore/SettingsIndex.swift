import Foundation

/// Finds the System Settings panes: the ExtensionKit extensions that plug into System Settings, with the name
/// the sidebar shows and the address that opens each one.
public enum SettingsIndex {
    public static let defaultDirectory = URL(
        fileURLWithPath: "/System/Library/ExtensionKit/Extensions", isDirectory: true
    )
    static let extensionPoint = "com.apple.Settings.extension.ui"
    static let urlScheme = "x-apple.systempreferences:"
    static let detail = "System Settings"

    /// Panes whose bundle carries an internal name and no localized one.
    private static let nameOverrides: [String: (name: String, aliases: [String])] = [
        "com.apple.Battery-Settings.extension": ("Battery", ["Energy", "Power"]),
    ]
    /// Not panes a person looks for: internal ones, or shown only with hardware that is rarely there.
    private static let hidden: Set<String> = [
        "com.apple.FollowUpSettings.FollowUpSettingsExtension",
        "com.apple.HeadphoneSettings",
        "com.apple.CD-DVD-Settings.extension",
        "com.apple.ClassKit-Settings.extension",
        "com.apple.Classroom-Settings.extension",
    ]

    public static func scan(directory: URL = defaultDirectory, fileManager: FileManager = .default) -> [AppEntry] {
        guard let children = try? fileManager.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]
        ) else { return [] }
        return children
            .filter { $0.pathExtension == "appex" }
            .compactMap(entry(for:))
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    static func entry(for url: URL) -> AppEntry? {
        // Read the plist directly first: only the few settings extensions are loaded as bundles.
        guard let info = infoDictionary(of: url),
              let attributes = info["EXAppExtensionAttributes"] as? [String: Any],
              attributes["EXExtensionPointIdentifier"] as? String == extensionPoint,
              let bundleID = info["CFBundleIdentifier"] as? String,
              !hidden.contains(bundleID)
        else { return nil }

        let fileName = url.deletingPathExtension().lastPathComponent
        let rawName = info["CFBundleDisplayName"] as? String
        let localized = Bundle(url: url)?.localizedInfoDictionary?["CFBundleDisplayName"] as? String
        let override = nameOverrides[bundleID]
        let name = override?.name ?? localized ?? rawName ?? fileName
        let aliases = (override?.aliases ?? []) + [rawName, fileName].compactMap { $0 }
        return AppEntry(name: name, path: url.path, aliases: aliases, openURL: urlScheme + bundleID, detail: detail)
    }

    private static func infoDictionary(of bundle: URL) -> [String: Any]? {
        let plist = bundle.appendingPathComponent("Contents/Info.plist")
        guard let data = try? Data(contentsOf: plist) else { return nil }
        return (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any]
    }
}
