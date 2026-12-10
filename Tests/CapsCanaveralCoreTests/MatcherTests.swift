import Testing
@testable import CapsCanaveralCore

@Suite struct MatcherTests {
    @Test func emptyQueryMatchesNothing() {
        #expect(Matcher.score(query: "", name: "Safari") == nil)
    }

    @Test func nonMatchingQueryIsNil() {
        #expect(Matcher.score(query: "xyz", name: "Safari") == nil)
    }

    @Test func caseAndAccentsAreIgnored() {
        #expect(Matcher.score(query: "SAF", name: "safari") != nil)
        #expect(Matcher.score(query: "apercu", name: "Aperçu") != nil)
    }

    @Test func exactBeatsPrefix() throws {
        let exact = try #require(Matcher.score(query: "notes", name: "Notes"))
        let prefix = try #require(Matcher.score(query: "notes", name: "Notes Plus"))
        #expect(exact > prefix)
    }

    @Test func prefixBeatsWordStart() throws {
        let prefix = try #require(Matcher.score(query: "te", name: "Terminal"))
        let word = try #require(Matcher.score(query: "te", name: "Activity Text"))
        #expect(prefix > word)
    }

    @Test func shorterNameWinsAmongPrefixes() throws {
        let short = try #require(Matcher.score(query: "ma", name: "Mail"))
        let long = try #require(Matcher.score(query: "ma", name: "Maps and Directions"))
        #expect(short > long)
    }

    @Test func wordStartBeatsInitials() throws {
        let word = try #require(Matcher.score(query: "st", name: "Visual Studio"))
        let initials = try #require(Matcher.score(query: "st", name: "Sound Tool"))
        #expect(word > initials)
    }

    @Test func initialsMatch() {
        #expect(Matcher.score(query: "vsc", name: "Visual Studio Code") != nil)
    }

    @Test func camelCaseWordsCount() {
        #expect(Matcher.score(query: "time", name: "TextTimeMachine") != nil)
        #expect(Matcher.score(query: "ttm", name: "TextTimeMachine") != nil)
    }

    @Test func initialsBeatSubstring() throws {
        let initials = try #require(Matcher.score(query: "ad", name: "Audio Devices"))
        let substring = try #require(Matcher.score(query: "ad", name: "Shadow"))
        #expect(initials > substring)
    }

    @Test func substringBeatsSubsequence() throws {
        let substring = try #require(Matcher.score(query: "ari", name: "Safari"))
        let fuzzy = try #require(Matcher.score(query: "ari", name: "Arcade Item"))
        #expect(substring > fuzzy)
    }

    @Test func subsequenceMatches() {
        #expect(Matcher.score(query: "slk", name: "Slack") != nil)
    }

    @Test func normalizeTrimsAndFolds() {
        #expect(Matcher.normalize("  Aperçu ") == "apercu")
    }
}
