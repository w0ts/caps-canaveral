import Testing
@testable import CapsCanaveralCore

struct ResultActionTests {
    @Test func anAppCanBeOpenedShownInFinderAndItsPathCopied() {
        let app = AppEntry(name: "Picasim", path: "/Applications/Picasim.app")

        #expect(ResultAction.available(for: app).map(\.title) == ["Open", "Show in Finder", "Copy Path"])
    }

    @Test func aSettingsPaneCanOnlyBeOpened() {
        let pane = AppEntry(name: "Battery", path: "/System/Battery.appex", openURL: "x-apple.systempreferences:battery")

        #expect(ResultAction.available(for: pane) == [.open])
    }
}
