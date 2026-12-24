import XCTest
@testable import Filmcard

/// Sentences the app shows are written without em dashes. A lone "—" still marks an empty value
/// (`RecipeRow.objectNumber(0)`), and the log and the diagnostics report keep their own format.
final class MessageStyleTests: XCTestCase {
    private func result(_ outcome: SlotOutcome, rejecting prop: FujiPTP.PresetProp) -> SlotWriteResult {
        SlotWriteResult(slot: 3, outcome: outcome, nameWritten: true, nameApplied: "Style",
                        clampedFields: [],
                        fields: [FieldResult(code: prop.rawValue, field: prop.debugName, isRecipeField: true,
                                             outcome: .rejected(code: FujiPTP.responseInvalidDevicePropValue),
                                             wrote: FujiEncoding.packU16(1))],
                        errorMessage: nil)
    }

    private func assertNoEmDash(_ texts: [String?], file: StaticString = #filePath, line: UInt = #line) {
        for text in texts {
            guard let text else { XCTFail("a message is missing", file: file, line: line); continue }
            XCTAssertFalse(text.contains("\u{2014}"), text, file: file, line: line)
        }
    }

    func testCameraErrorsHaveNoEmDash() {
        assertNoEmDash([
            CameraError.ptpError(code: FujiPTP.responseDeviceBusy).message,
            CameraError.slotSelectIgnored(asked: 2, got: 1).message,
            CameraBackup.slotCannotBeEmptied,
        ])
    }

    func testPushResultsHaveNoEmDash() {
        assertNoEmDash([
            result(.partiallyApplied, rejecting: .dynamicRange).plainLanguageState,
            result(.unknown, rejecting: .dynamicRange).plainLanguageState,
            result(.partiallyApplied, rejecting: .dynamicRange).dynamicRangeRefusalHint,
            result(.partiallyApplied, rejecting: .dRangePriority).dRangePriorityRefusalHint,
        ])
    }
}
