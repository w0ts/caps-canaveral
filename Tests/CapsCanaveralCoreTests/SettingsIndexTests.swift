import Foundation
import Testing
@testable import CapsCanaveralCore

@Suite struct SettingsIndexTests {
    /// Writes a minimal .appex bundle: Contents/Info.plist with the given identifier, name and extension point.
    private func makeExtension(
        in root: URL, file: String, id: String, displayName: String?, point: String = SettingsIndex.extensionPoint
    ) throws {
        let contents = root.appendingPathComponent("\(file).appex/Contents", isDirectory: true)
        try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)
        var info: [String: Any] = [
            "CFBundleIdentifier": id,
            "EXAppExtensionAttributes": ["EXExtensionPointIdentifier": point],
        ]
        if let displayName { info["CFBundleDisplayName"] = displayName }
        let data = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        try data.write(to: contents.appendingPathComponent("Info.plist"))
    }

    private func makeRoot() throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("caps-canaveral-settings-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }

    @Test func listsOnlySettingsPanes() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        try makeExtension(in: root, file: "Sound", id: "com.apple.Sound-Settings.extension", displayName: "Sound")
        try makeExtension(in: root, file: "Share", id: "com.example.share", displayName: "Share", point: "com.apple.share")
        let panes = SettingsIndex.scan(directory: root)
        #expect(panes.map(\.name) == ["Sound"])
        #expect(panes[0].openURL == "x-apple.systempreferences:com.apple.Sound-Settings.extension")
        #expect(panes[0].detail == "System Settings")
        #expect(panes[0].path.hasSuffix("Sound.appex"))
    }

    @Test func internalNamesAreReplacedAndHiddenPanesSkipped() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        try makeExtension(in: root, file: "PowerPreferences", id: "com.apple.Battery-Settings.extension", displayName: "PowerPreferences")
        try makeExtension(in: root, file: "FollowUpSettingsExtension", id: "com.apple.FollowUpSettings.FollowUpSettingsExtension", displayName: "FollowUp")
        let panes = SettingsIndex.scan(directory: root)
        #expect(panes.map(\.name) == ["Battery"])
    }

    @Test func rawAndFileNamesAreAliases() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        try makeExtension(in: root, file: "Wi-Fi", id: "com.apple.wifi-settings-extension", displayName: "WiFiSettings")
        let pane = try #require(SettingsIndex.scan(directory: root).first)
        #expect(pane.searchNames.contains("Wi-Fi"))
        #expect(Matcher.score(query: "wifi", name: "WiFiSettings") != nil)
    }

    @Test func missingDirectoryGivesNothing() {
        #expect(SettingsIndex.scan(directory: URL(fileURLWithPath: "/nonexistent-\(UUID().uuidString)")).isEmpty)
    }

    @Test func realSystemFindsPrivacyAndSecurityForPriv() throws {
        let panes = SettingsIndex.scan()
        let ranked = Ranker.rank(query: "priv", apps: panes, memory: PickMemory(), limit: 3)
        let first = try #require(ranked.first)
        #expect(first.searchNames.contains { $0.hasPrefix("Privacy") })
        #expect(first.openURL == "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension")
    }

    @Test func plainAppsHaveNoOpenURL() {
        #expect(AppEntry(name: "Safari", path: "/A/Safari.app").openURL == nil)
        #expect(AppEntry(name: "Safari", path: "/A/Safari.app").detail == nil)
    }
}
