import SwiftUI
import UIKit
import XCTest
@testable import FujiCookbook

/// A landscape photo is wider than its square tile and is cut to it. Its taps must be cut too, or
/// tapping one frame selects its neighbour (simulator, 2026-12-24).
@MainActor
final class ContactSheetTapTests: XCTestCase {
    /// A UIKit view behind the tile: a tap the tile doesn't take reaches it.
    private final class Backdrop: UIView {}

    private struct BackdropView: UIViewRepresentable {
        func makeUIView(context: Context) -> Backdrop { Backdrop() }
        func updateUIView(_ view: Backdrop, context: Context) {}
    }

    func testATileTakesTapsOnlyInsideItsSquare() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let landscape = UIGraphicsImageRenderer(size: CGSize(width: 300, height: 100), format: format).image {
            UIColor.gray.setFill()
            $0.fill(CGRect(x: 0, y: 0, width: 300, height: 100))
        }
        // The tile covers x 100–200; uncut, the photo would cover x 0–300.
        let host = UIHostingController(rootView: ZStack {
            BackdropView()
            Button {} label: {
                DSContactSheetTile(image: Image(uiImage: landscape), frameNumber: "1292", isSelected: true)
            }
            .buttonStyle(.plain)
            .frame(width: 100, height: 100)
        }
        .frame(width: 300, height: 300)
        .ignoresSafeArea())
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
        window.rootViewController = host
        window.isHidden = false
        window.layoutIfNeeded()
        defer { window.isHidden = true }

        func reachesTheBackdrop(_ x: CGFloat) -> Bool {
            host.view.hitTest(CGPoint(x: x, y: 150), with: nil) is Backdrop
        }
        XCTAssertFalse(reachesTheBackdrop(150), "the tile takes a tap on its middle")
        XCTAssertTrue(reachesTheBackdrop(85), "a tap left of the tile isn't the tile's")
        XCTAssertTrue(reachesTheBackdrop(215), "a tap right of the tile isn't the tile's")
    }
}
