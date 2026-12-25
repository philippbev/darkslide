import XCTest
import SwiftUI
@testable import Filmcard

/// The comparison viewer's gestures have a counterpart VoiceOver can reach.
final class ComparisonAccessibilityTests: XCTestCase {
    func testTheDividerMovesInStepsAndStopsAtTheEdges() {
        XCTAssertEqual(CurtainDivider.adjusted(0.5, .increment), 0.6, accuracy: 0.001)
        XCTAssertEqual(CurtainDivider.adjusted(0.5, .decrement), 0.4, accuracy: 0.001)
        XCTAssertEqual(CurtainDivider.adjusted(0.95, .increment), 1)
        XCTAssertEqual(CurtainDivider.adjusted(0.05, .decrement), 0)
    }

    func testTheDividerSaysWhoseShareItIs() {
        XCTAssertEqual(CurtainDivider.spokenValue(0.6, leading: "Acros Pro"), "60 percent Acros Pro")
    }

    func testZoomGoesToTheCloseUpAndBackToFit() {
        var transform = SyncedTransform()
        transform.zoom(.closer)
        XCTAssertEqual(transform.scale, SyncedTransform.doubleTapScale)
        transform.offset = CGSize(width: 20, height: 5)
        transform.zoom(.fit)
        XCTAssertEqual(transform, SyncedTransform())
    }
}
