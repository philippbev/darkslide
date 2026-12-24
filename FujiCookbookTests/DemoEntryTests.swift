import XCTest
@testable import FujiCookbook

/// What the Camera tab offers someone with no camera. App Review depends on it: a demo that hides
/// behind a switch in Settings is one the reviewer doesn't find.
final class DemoEntryTests: XCTestCase {
    func testTheDemoCameraAndCardNeedNoDiagnosticTools() {
        XCTAssertEqual(DemoEntry.offered(diagnostics: false), [.camera, .card])
    }

    func testTheDiagnosticBodyStaysBehindTheDiagnosticTools() {
        XCTAssertEqual(DemoEntry.offered(diagnostics: true), [.camera, .card, .gfx100])
    }
}
