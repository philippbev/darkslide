import XCTest
@testable import FujiCookbook

/// What version 1 leaves out (`FeatureFlags`), and that nothing of it is left half on.
final class VersionOneFeaturesTests: XCTestCase {
    /// The target is still called FujiCookbook; the name iOS and Apple's reviewers read isn't.
    func testTheAppCarriesItsOwnNameEverywhereTheSystemReadsIt() {
        for key in ["CFBundleName", "CFBundleDisplayName"] {
            XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: key) as? String, "Filmcard", key)
        }
    }

    func testVersionOneShipsWithoutSync() {
        XCTAssertFalse(FeatureFlags.iCloudSyncEnabled, """
            iCloud sync is on. docs/privacy-policy.md says this version has none; update it and work \
            through the list on the flag, then change this assertion.
            """)
    }

    func testAPreferenceFromAnEarlierBuildOpensNoCloudStoreWhileSyncIsOff() {
        XCTAssertFalse(FujiCookbookApp.wantsCloud(preference: true, isAppGroup: true, syncEnabled: false))
    }

    func testWithSyncOnThePreferenceAndTheAppGroupDecide() {
        XCTAssertTrue(FujiCookbookApp.wantsCloud(preference: true, isAppGroup: true, syncEnabled: true))
        XCTAssertFalse(FujiCookbookApp.wantsCloud(preference: false, isAppGroup: true, syncEnabled: true))
        XCTAssertFalse(FujiCookbookApp.wantsCloud(preference: true, isAppGroup: false, syncEnabled: true))
    }

    func testVersionOneShipsWithoutLocationTrack() {
        XCTAssertFalse(FeatureFlags.locationTrackEnabled, """
            Location Track is on. docs/privacy-policy.md says this version records no location; update \
            it and work through the list on the flag, then change this assertion.
            """)
    }

    /// A track an earlier build recorded must not place photos while the switch for it is hidden.
    func testStoredTracksAreReadOnlyWhileLocationTrackIsOn() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("VersionOneFeaturesTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = LocationTrackStore(directory: directory)
        try LocationTrack.demoTracks().forEach { try store.save($0) }

        XCTAssertFalse(PhotoImportModel.recordedPoints(in: store, enabled: true).isEmpty, "precondition")
        XCTAssertTrue(PhotoImportModel.recordedPoints(in: store, enabled: false).isEmpty)
    }

    /// App Review rejects background modes an app declares and doesn't use, and a feature that
    /// returns without its mode stops working in the background.
    func testTheAppDeclaresExactlyTheBackgroundModesItUses() {
        let modes = Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String] ?? []
        XCTAssertEqual(modes.contains("remote-notification"), FeatureFlags.iCloudSyncEnabled)
        XCTAssertEqual(modes.contains("location"), FeatureFlags.locationTrackEnabled)
    }
}
