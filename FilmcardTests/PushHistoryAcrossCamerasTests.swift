import XCTest
@testable import Filmcard

/// What each slot held before a push is on disk in the newest report only, and every connect starts
/// a new one. A connect to something else in between (the Demo Camera, a second body, the same
/// camera in Card Reader mode) must not cost the user their undo.
@MainActor
final class PushHistoryAcrossCamerasTests: XCTestCase {

    private let original = [FujiPTP.PresetProp.filmSimulation.rawValue: FujiEncoding.packU16(0x0B)]

    override func setUpWithError() throws {
        try super.setUpWithError()
        CameraReportStore.deleteLatest()
        try XCTSkipIf(CameraReportStore.latestURL == nil, "no App Group container in this test host")
    }

    override func tearDown() {
        CameraReportStore.deleteLatest()
        super.tearDown()
    }

    private func report(_ name: String = "FUJIFILM X100VI", transport: String = "usb",
                        usbProduct: Int = 0x0305) -> CameraCompatibilityReport {
        CameraCompatibilityReport.begin(
            productName: name, transport: transport, usb: USBIdentity(vendorID: 0x04CB, productID: usbProduct),
            modelID: nil, identification: "exact", firmwareVersion: nil, verification: nil, assumedSlotCount: 7)
    }

    /// One session: a fresh report that is saved and, as a connect does, takes over the history.
    private func session(_ recorder: CompatibilityReportRecorder, _ report: CameraCompatibilityReport,
                         reachesTheSlots: Bool = true) {
        recorder.begin(report)
        if reachesTheSlots { recorder.carryHistoryForward() }
        recorder.persist()
    }

    private func push(_ recorder: CompatibilityReportRecorder) {
        let result = SlotWriteResult(
            slot: 3, outcome: .applied, nameWritten: true, nameApplied: "New", clampedFields: [],
            fields: [FieldResult(code: FujiPTP.PresetProp.filmSimulation.rawValue, field: "Film Simulation",
                                 isRecipeField: true, outcome: .written, wrote: FujiEncoding.packU16(2))])
        recorder.update {
            $0.record(push: result, at: CameraCompatibilityReport.timestamp(), modelID: "X100VI",
                      firmwareVersion: nil, slotBefore: original, nameBefore: "Mine")
        }
        recorder.persist()
    }

    private func pushed() -> CompatibilityReportRecorder {
        let recorder = CompatibilityReportRecorder()
        session(recorder, report())
        push(recorder)
        return recorder
    }

    /// A storage mode ends the connect before the history is carried, and may show another USB
    /// product id than USB RAW Conv. mode does.
    func testAConnectInCardReaderModeKeepsTheUndo() {
        let recorder = pushed()
        session(recorder, report(usbProduct: 0x0306), reachesTheSlots: false)
        session(recorder, report(usbProduct: 0x0306), reachesTheSlots: false)

        session(recorder, report())

        XCTAssertEqual(recorder.history.lastPushPriorBytes(forSlot: 3), original)
        XCTAssertEqual(recorder.history.lastPushPriorName(forSlot: 3), "Mine")
    }

    func testTheDemoCameraAndASecondBodyKeepTheUndo() {
        let recorder = pushed()
        session(recorder, report("Demo Camera (no hardware)", transport: "demo"))
        push(recorder)
        session(recorder, report("FUJIFILM X-T50"))
        XCTAssertNil(recorder.history.lastPushPriorBytes(forSlot: 3), "and neither takes the other's history")

        session(recorder, report())

        XCTAssertEqual(recorder.history.lastPushPriorBytes(forSlot: 3), original)
        XCTAssertEqual(recorder.report?.pushes?.count, 1)
    }

    func testAnOrdinaryReconnectCarriesEachPushOnce() {
        let recorder = pushed()
        session(recorder, report())
        session(recorder, report())
        XCTAssertEqual(recorder.report?.pushes?.count, 1)
    }

    /// Clear Diagnostics promises that slot contents are gone, the report set aside included.
    func testClearDiagnosticsStripsTheReportSetAside() {
        let recorder = pushed()
        session(recorder, report("Demo Camera (no hardware)", transport: "demo"))
        XCTAssertNotNil(CameraReportStore.loadPrevious()?.pushes?.first?.slotBefore, "precondition")

        CameraReportStore.stripLatestToDriftBaseline()

        XCTAssertNil(CameraReportStore.loadLatest())
        XCTAssertEqual(CameraReportStore.loadPrevious()?.pushes?.count, 1, "the drift baseline stays")
        XCTAssertNil(CameraReportStore.loadPrevious()?.pushes?.first?.slotBefore)
        XCTAssertNil(CameraReportStore.loadPrevious()?.pushes?.first?.nameBefore)
    }
}
