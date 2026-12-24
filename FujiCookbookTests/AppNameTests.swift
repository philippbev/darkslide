import XCTest
@testable import FujiCookbook

/// The name reaches people in places no Swift code reads: the Home Screen and iOS's permission
/// dialogs. These read the built Info.plist, so a rename that misses one of them fails here.
final class AppNameTests: XCTestCase {
    private func text(_ key: String) throws -> String {
        try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: key) as? String, key)
    }

    func testTheHomeScreenShowsTheAppsName() throws {
        XCTAssertEqual(try text("CFBundleDisplayName"), "Filmcard")
    }

    func testThePermissionDialogsNameTheApp() throws {
        for key in ["NSCameraUsageDescription", "NSPhotoLibraryAddUsageDescription",
                    "NSLocationWhenInUseUsageDescription"] {
            XCTAssertTrue(try text(key).hasPrefix("Filmcard "), key)
        }
    }
}
