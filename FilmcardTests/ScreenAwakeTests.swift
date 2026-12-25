import UIKit
import XCTest
@testable import Filmcard

@MainActor
final class ScreenAwakeTests: XCTestCase {

    /// A device that locks itself during a push can drop the camera half-way through a slot.
    func testTheScreenStaysOnForTheWorkAndNoLonger() async {
        let duringWork = await ScreenAwake.during { UIApplication.shared.isIdleTimerDisabled }
        XCTAssertTrue(duringWork)
        XCTAssertFalse(UIApplication.shared.isIdleTimerDisabled)
    }
}
