import Foundation
import Testing
@testable import CapsCanaveralCore

@Suite struct UpdateCheckTests {
    private let digest = String(repeating: "ab", count: 32)

    private func asset(_ name: String, url: String? = nil, digest: String? = nil) -> [String: Any] {
        [
            "name": name,
            "browser_download_url": url ?? "\(UpdateCheck.downloadsPrefix)v1.2.0/\(name)",
            "digest": digest ?? "sha256:\(self.digest)",
        ]
    }

    @Test func parsesVersions() {
        #expect(UpdateCheck.parse("v1.2.0") == [1, 2])
        #expect(UpdateCheck.parse("1.2") == [1, 2])
        #expect(UpdateCheck.parse("0.10.3-beta") == [0, 10, 3])
        #expect(UpdateCheck.parse("nightly") == nil)
        #expect(UpdateCheck.parse("1..2") == nil)
    }

    @Test func comparesVersions() {
        #expect(UpdateCheck.isNewer("0.2.0", than: "0.1.9"))
        #expect(UpdateCheck.isNewer("1.0.1", than: "1.0"))
        #expect(!UpdateCheck.isNewer("1.0.0", than: "1.0"))
        #expect(!UpdateCheck.isNewer("0.9", than: "1.0"))
        #expect(!UpdateCheck.isNewer("2.0", than: "garbage"))
    }

    @Test func picksOurZipAmongAssets() throws {
        let picked = try #require(UpdateCheck.pickZip([
            asset("Caps-Canaveral-v1.2.0.dmg"),
            asset("Caps-Canaveral-v1.2.0.zip"),
        ]))
        #expect(picked.name == "Caps-Canaveral-v1.2.0.zip")
        #expect(picked.sha256 == digest)
    }

    @Test func refusesZipFromElsewhereOrWithoutDigest() {
        #expect(UpdateCheck.pickZip([asset("Caps-Canaveral-v1.zip", url: "https://evil.example/x.zip")]) == nil)
        #expect(UpdateCheck.pickZip([asset("Caps-Canaveral-v1.zip", digest: "md5:abc")]) == nil)
        #expect(UpdateCheck.pickZip([asset("Other-v1.zip")]) == nil)
    }

    @Test func releaseFromGitHubJSON() throws {
        let json: [String: Any] = [
            "tag_name": "v1.2.0",
            "html_url": "https://github.com/w0ts/caps-canaveral/releases/tag/v1.2.0",
            "assets": [asset("Caps-Canaveral-v1.2.0.zip")],
        ]
        let release = try #require(UpdateCheck.release(from: JSONSerialization.data(withJSONObject: json)))
        #expect(release.version == "1.2.0")
        #expect(release.page.absoluteString == "https://github.com/w0ts/caps-canaveral/releases/tag/v1.2.0")
        #expect(release.zip?.name == "Caps-Canaveral-v1.2.0.zip")
    }

    @Test func foreignReleasePageFallsBackToOurs() {
        #expect(UpdateCheck.releasePage("https://evil.example/releases") == UpdateCheck.releasesPage)
        #expect(UpdateCheck.releasePage(nil) == UpdateCheck.releasesPage)
    }
}
