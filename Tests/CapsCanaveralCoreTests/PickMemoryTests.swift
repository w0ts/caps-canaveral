import Foundation
import Testing
@testable import CapsCanaveralCore

@Suite struct PickMemoryTests {
    let t0 = Date(timeIntervalSince1970: 1_000)

    @Test func recordingReturnsNewValueAndLeavesOriginal() {
        let empty = PickMemory()
        let after = empty.recording(query: "S", path: "/Applications/Safari.app", at: t0)
        #expect(empty.picks.isEmpty)
        #expect(after.picks["s"] == "/Applications/Safari.app")
        #expect(after.lastLaunched["/Applications/Safari.app"] == t0)
    }

    @Test func lastPickWins() {
        let memory = PickMemory()
            .recording(query: "s", path: "/A/Safari.app", at: t0)
            .recording(query: "s", path: "/A/Slack.app", at: t0.addingTimeInterval(1))
        #expect(memory.picks["s"] == "/A/Slack.app")
    }

    @Test func emptyQueryRecordsOnlyLaunchTime() {
        let memory = PickMemory().recording(query: "  ", path: "/A/Safari.app", at: t0)
        #expect(memory.picks.isEmpty)
        #expect(memory.lastLaunched["/A/Safari.app"] == t0)
    }

    @Test func forgettingClearsEverything() {
        let memory = PickMemory().recording(query: "s", path: "/A/Safari.app", at: t0).forgettingAll()
        #expect(memory.picks.isEmpty)
        #expect(memory.lastLaunched.isEmpty)
    }

    @Test func pruningDropsMissingApps() {
        let memory = PickMemory()
            .recording(query: "s", path: "/A/Safari.app", at: t0)
            .recording(query: "x", path: "/A/Gone.app", at: t0)
            .pruning(keeping: ["/A/Safari.app"])
        #expect(memory.picks == ["s": "/A/Safari.app"])
        #expect(memory.lastLaunched.keys.sorted() == ["/A/Safari.app"])
    }

    @Test func roundTripsThroughJSON() throws {
        let memory = PickMemory().recording(query: "te", path: "/A/Terminal.app", at: t0)
        let data = try JSONEncoder().encode(memory)
        #expect(try JSONDecoder().decode(PickMemory.self, from: data) == memory)
    }
}
