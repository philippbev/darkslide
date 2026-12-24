import UIKit
import XCTest
@testable import FujiCookbook

/// The photo viewer's fit, across the size changes a rotation or a folding iPhone brings.
@MainActor
final class ZoomableImageTests: XCTestCase {

    private func makeViewer(_ imageSize: CGSize) -> (UIScrollView, ZoomableImage.Coordinator, UIImageView) {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: imageSize, format: format).image { _ in }
        let imageView = UIImageView(image: image)
        let coordinator = ZoomableImage.Coordinator()
        coordinator.imageView = imageView
        let scrollView = UIScrollView()
        scrollView.delegate = coordinator
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.addSubview(imageView)
        return (scrollView, coordinator, imageView)
    }

    func testThePhotoFitsAgainAfterTheScreenChangesSize() {
        let (scrollView, coordinator, imageView) = makeViewer(CGSize(width: 1200, height: 800))
        for size in [CGSize(width: 300, height: 600), CGSize(width: 600, height: 500), CGSize(width: 300, height: 600)] {
            scrollView.frame = CGRect(origin: .zero, size: size)
            coordinator.layout(scrollView)
            XCTAssertEqual(imageView.frame.width, size.width, accuracy: 1)
            XCTAssertEqual(scrollView.zoomScale, scrollView.minimumZoomScale, accuracy: 0.001)
        }
    }

    func testLayingOutAgainAtTheSameSizeKeepsTheFit() {
        let (scrollView, coordinator, imageView) = makeViewer(CGSize(width: 1200, height: 800))
        scrollView.frame = CGRect(x: 0, y: 0, width: 300, height: 600)
        coordinator.layout(scrollView)
        coordinator.invalidateLayout()
        coordinator.layout(scrollView)
        XCTAssertEqual(imageView.frame.width, 300, accuracy: 1)
    }
}
