import XCTest
import SwiftUI
@testable import Filmcard

/// At the accessibility text sizes the archive's parts stack and grow instead of cutting their text
/// off. Below them they keep the specification's layout.
@MainActor
final class LargeTextLayoutTests: XCTestCase {
    /// The width of a card on the closed iPhone Duo.
    private let width: CGFloat = 350

    private func size(_ view: some View, at typeSize: DynamicTypeSize) -> CGSize {
        let host = UIHostingController(rootView: view.environment(\.dynamicTypeSize, typeSize))
        return host.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
    }

    func testOnlyTheAccessibilitySizesChangeTheLayout() {
        for typeSize in DynamicTypeSize.allCases {
            let large = typeSize >= .accessibility1
            XCTAssertEqual(DSTextSize.slotColumns(typeSize), large ? 2 : 4, "\(typeSize)")
            XCTAssertEqual(DSTextSize.contactSheetColumns(typeSize), large ? 2 : 3, "\(typeSize)")
            XCTAssertEqual(DSTextSize.dataSheetColumns(typeSize), large ? 1 : 2, "\(typeSize)")
            XCTAssertEqual(DSTextSize.lines(typeSize), large ? 3 : 1, "\(typeSize)")
        }
    }

    func testDataSheetFieldsStackAtAccessibilitySizes() {
        let fields = [DSDataField(label: "Color", value: "+2"), DSDataField(label: "Grain", value: "Weak")]
        for (typeSize, rows) in [(DynamicTypeSize.large, 1.0), (.accessibility3, 2.0)] {
            let one = size(DSDataSheet(fields: [fields[0]]), at: typeSize).height
            let both = size(DSDataSheet(fields: fields), at: typeSize).height
            XCTAssertEqual(both, one * rows, accuracy: 3, "\(typeSize)")
        }
    }

    func testALongKeyLabelWrapsOnlyAtAccessibilitySizes() {
        func height(_ title: String, _ typeSize: DynamicTypeSize) -> CGFloat {
            size(Button(title) {}.buttonStyle(.dsPrimary), at: typeSize).height
        }
        XCTAssertEqual(height("Load Roll onto Camera", .large), DSSize.primaryKeyHeight, accuracy: 0.5)
        XCTAssertGreaterThan(height("Load Roll onto Camera", .accessibility5), height("Load", .accessibility5) + 20)
    }

    func testARecipeRowKeepsItsWholeNameAtAccessibilitySizes() {
        func height(_ name: String, _ typeSize: DynamicTypeSize) -> CGFloat {
            size(DSRecipeRow(simulation: .classicChrome, objectNumber: "004", name: name, meta: "Grain Weak", slot: "C1"),
                 at: typeSize).height
        }
        let long = "Summer Evening Classic Chrome"
        XCTAssertEqual(height(long, .large), height("Late", .large), accuracy: 0.5)
        XCTAssertGreaterThan(height(long, .accessibility3), height("Late", .accessibility3) + 20)
    }

    func testTheActionBarStopsGrowingAtTheFirstAccessibilitySize() {
        func height(_ typeSize: DynamicTypeSize) -> CGFloat {
            size(DSFloatingActionBar(status: "Target C3") {
                Button("Load Roll onto Camera") {}.buttonStyle(.dsPrimary)
            }, at: typeSize).height
        }
        XCTAssertGreaterThan(height(.accessibility1), height(.large))
        XCTAssertEqual(height(.accessibility5), height(.accessibility1), accuracy: 0.5)
    }

    func testARollsFrameStopsGrowingBeforeItsWordsBreak() {
        func height(_ typeSize: DynamicTypeSize) -> CGFloat {
            let frame = DSFilmFrame(slot: 1, content: .recipe(.init(name: "Reportage", simulation: .classicChrome,
                                                                    objectNumber: "001")))
            return size(DSFilmFrameKey(frame: frame, isSelected: false) {}, at: typeSize).height
        }
        XCTAssertGreaterThan(height(.accessibility2), height(.large))
        XCTAssertEqual(height(.accessibility5), height(.accessibility2), accuracy: 0.5)
    }

    func testComparedValuesStackAtAccessibilitySizes() {
        func height(_ a: String, _ typeSize: DynamicTypeSize) -> CGFloat {
            size(DiffValues(a: a, b: "Velvia"), at: typeSize).height
        }
        XCTAssertLessThan(height("Provia", .large), 30)
        // Whole words: a second line for the second word, never one per letter.
        let word = height("Provia", .accessibility3)
        XCTAssertGreaterThan(word, 80)
        XCTAssertLessThan(height("Classic Chrome", .accessibility5), height("Provia", .accessibility5) * 1.6)
    }

    func testATagWiderThanTheRowStaysInsideIt() {
        let tags = DSFlowLayout {
            DSTag(text: "A roll with a deliberately very long name that no phone fits on one line")
            DSTag(text: "Street")
        }
        let host = UIHostingController(rootView: tags.frame(width: width).environment(\.dynamicTypeSize, .large))
        let fitted = host.sizeThatFits(in: CGSize(width: 2000, height: 2000))
        let single = size(DSTag(text: "Street"), at: .large).height
        XCTAssertEqual(fitted.height, single * 2 + DSSpacing.s, accuracy: 1)
    }

    func testBarTitlesScaleOnceAndStopBeforeTheyOutgrowTheBar() {
        let normal = DSAppearance.titleFonts(for: UITraitCollection(preferredContentSizeCategory: .large))
        XCTAssertEqual(normal.inline.pointSize, 17, accuracy: 0.5)
        XCTAssertEqual(normal.large.pointSize, 34, accuracy: 0.5)
        let largest = DSAppearance.titleFonts(
            for: UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge))
        XCTAssertLessThanOrEqual(largest.inline.pointSize, 22)
        XCTAssertGreaterThan(largest.inline.pointSize, 17)
        XCTAssertLessThanOrEqual(largest.large.pointSize, 48)
    }
}
