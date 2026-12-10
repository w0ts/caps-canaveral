import Foundation
import Testing
@testable import CapsCanaveralCore

@Suite struct RankerTests {
    let apps = [
        AppEntry(name: "Safari", path: "/A/Safari.app"),
        AppEntry(name: "Slack", path: "/A/Slack.app"),
        AppEntry(name: "System Settings", path: "/A/System Settings.app"),
        AppEntry(name: "Terminal", path: "/A/Terminal.app"),
        AppEntry(name: "TextEdit", path: "/A/TextEdit.app"),
    ]
    let t0 = Date(timeIntervalSince1970: 1_000)

    private func names(
        _ query: String, _ memory: PickMemory = PickMemory(), limit: Int = 8, in list: [AppEntry]? = nil
    ) -> [String] {
        Ranker.rank(query: query, apps: list ?? apps, memory: memory, limit: limit).map(\.name)
    }

    @Test func shortPickDoesNotCarryOverOnWeakMatch() {
        // "mas" is only a scattered-letters match for "Messages", but a name prefix of "Maps".
        let list = [AppEntry(name: "Messages", path: "/A/Messages.app"), AppEntry(name: "Maps", path: "/A/Maps.app")]
        let memory = PickMemory().recording(query: "m", path: "/A/Messages.app", at: t0)
        #expect(names("mas", memory, in: list).first == "Maps")
        #expect(names("mes", memory, in: list).first == "Messages")
    }

    @Test func exactPickWinsEvenOnWeakMatch() {
        let list = [AppEntry(name: "Messages", path: "/A/Messages.app"), AppEntry(name: "Maps", path: "/A/Maps.app")]
        let memory = PickMemory().recording(query: "mas", path: "/A/Messages.app", at: t0)
        #expect(names("mas", memory, in: list).first == "Messages")
    }

    @Test func emptyQueryGivesNothing() {
        #expect(names("").isEmpty)
    }

    @Test func plainScoreOrderWithoutMemory() {
        #expect(names("s") == ["Slack", "Safari", "System Settings"])
    }

    @Test func rememberedPickComesFirstForSameLetters() {
        let memory = PickMemory().recording(query: "s", path: "/A/System Settings.app", at: t0)
        #expect(names("s", memory).first == "System Settings")
    }

    @Test func rememberedPickOfShorterPrefixCarriesOver() {
        let memory = PickMemory().recording(query: "s", path: "/A/System Settings.app", at: t0)
        #expect(names("sy", memory).first == "System Settings")
    }

    @Test func longestRememberedPrefixWins() {
        let memory = PickMemory()
            .recording(query: "s", path: "/A/Safari.app", at: t0)
            .recording(query: "sl", path: "/A/Slack.app", at: t0)
        #expect(names("sla", memory).first == "Slack")
    }

    @Test func rememberedPickThatNoLongerMatchesIsIgnored() {
        let memory = PickMemory().recording(query: "s", path: "/A/Safari.app", at: t0)
        #expect(names("sl", memory).first == "Slack")
    }

    @Test func rememberedPickOfMissingAppIsIgnored() {
        let memory = PickMemory().recording(query: "t", path: "/A/Gone.app", at: t0)
        #expect(names("t", memory).first == "Terminal")
    }

    @Test func recentlyLaunchedBreaksTies() {
        // "Terminal" and "TextEdit" are equal "te" prefix matches (8 letters each); "System Settings" follows as a substring.
        let memory = PickMemory().recording(query: "", path: "/A/TextEdit.app", at: t0)
        #expect(names("te", memory) == ["TextEdit", "Terminal", "System Settings"])
    }

    @Test func limitIsApplied() {
        #expect(names("s", limit: 2).count == 2)
    }

    @Test func rememberedPickIsNotDuplicated() {
        let memory = PickMemory().recording(query: "s", path: "/A/Safari.app", at: t0)
        #expect(names("s", memory).filter { $0 == "Safari" }.count == 1)
    }
}
