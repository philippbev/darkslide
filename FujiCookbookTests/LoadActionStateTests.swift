import XCTest
@testable import FujiCookbook

/// The bar under a recipe and a roll names the one step that comes next.
final class LoadActionStateTests: XCTestCase {
    private func state(emptyNote: String? = nil, isConnected: Bool = true, canPush: Bool = true,
                       cameraName: String? = "X100VI", blockReason: String? = nil) -> LoadActionState {
        LoadActionState(emptyNote: emptyNote, isConnected: isConnected, canPush: canPush,
                        cameraName: cameraName, blockReason: blockReason)
    }

    func testNothingToLoadComesBeforeConnecting() {
        XCTAssertEqual(state(emptyNote: "Tap a slot", isConnected: false, canPush: false), .nothingToLoad("Tap a slot"))
    }

    func testWithoutACameraTheBarLeadsToConnecting() {
        XCTAssertEqual(state(isConnected: false, canPush: false), .notConnected)
    }

    func testABodyTheAppCantWriteToSaysWhy() {
        XCTAssertEqual(state(canPush: false, blockReason: "Not verified."), .blocked(camera: "X100VI", reason: "Not verified."))
        XCTAssertEqual(state(canPush: false, cameraName: nil),
                       .blocked(camera: "Camera", reason: "Push isn't available for this camera."))
    }

    func testReadyNamesTheCameraAndWhatAPushDoes() {
        XCTAssertEqual(state().status, "X100VI   Write  Read back  Verify")
    }
}
