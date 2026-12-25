import XCTest
@testable import Filmcard

/// The recovery copy a push reads before its first write is in the report, and on disk, before
/// that write — so a push the cable or the app cuts off still records what the slot held, which is
/// the push Undo Last Push exists for.
@MainActor
final class InterruptedPushRecordTests: XCTestCase {

    /// `CameraReportStore` is a real file in the App Group, and a report adopts the push history of
    /// the last one describing the same body — so without this, one test's pushes show up in the
    /// next test's report.
    override func setUp() {
        super.setUp()
        CameraReportStore.deleteLatest()
    }

    private func connect() async -> (CameraServices, MockCameraTransport) {
        var faults = MockCameraFaults()
        faults.isInstant = true
        let transport = MockCameraTransport(faults: faults)
        let manager = CameraServices()
        await manager.connector.connectDemo(using: transport)
        return (manager, transport)
    }

    func testTheRecoveryCopyIsRecordedBeforeTheFirstWriteAndOutlivesTheSession() async throws {
        let (manager, transport) = await connect()
        let slotBefore = manager.slotReader.slots.first { $0.index == 2 }
        let held = expectation(description: "the first content write is in flight")
        await transport.holdNextWrite(to: FujiPTP.PresetProp.filmSimulation.rawValue) { held.fulfill() }
        let push = Task {
            await manager.slotWriter.push(settings: RecipeSettings(filmSimulation: .velvia), name: "Interrupted", toSlot: 2)
        }
        await fulfillment(of: [held], timeout: 10)

        let provisional = try XCTUnwrap(manager.reports.report?.pushes?.last, "the entry exists before the first write")
        XCTAssertEqual(manager.reports.report?.pushes?.count, 1)
        XCTAssertEqual(provisional.slot, 2)
        XCTAssertEqual(provisional.outcome, .unknown)
        XCTAssertEqual(provisional.errorMessage, CameraCompatibilityReport.interruptedPushMessage)
        XCTAssertFalse(provisional.slotBefore?.isEmpty ?? true, "with the slot's bytes")
        if let name = slotBefore?.name { XCTAssertEqual(provisional.nameBefore, name, "and its name") }
        XCTAssertNotNil(SlotHistory(report: manager.reports.report).lastPushPriorBytes(forSlot: 2),
                        "so Undo Last Push has something to put back")

        // The session ends under the push, which is what a pulled cable does.
        await manager.connector.disconnect()
        await transport.releaseHeldWrite()
        let result = await push.value
        XCTAssertEqual(result.outcome, .unknown)
        XCTAssertEqual(manager.reports.report?.pushes?.count, 1,
                       "the interrupted push's entry stands, and nothing is added to a session that is over")
        XCTAssertEqual(manager.reports.report?.pushes?.last?.outcome, .unknown)
        XCTAssertNotNil(SlotHistory(report: manager.reports.report).lastPushPriorBytes(forSlot: 2))
    }

    func testTheProvisionalEntryIsOnDiskBeforeTheFirstWrite() async throws {
        try XCTSkipIf(CameraReportStore.latestURL == nil, "no App Group container in this test host")
        let (manager, transport) = await connect()
        let held = expectation(description: "the first content write is in flight")
        await transport.holdNextWrite(to: FujiPTP.PresetProp.filmSimulation.rawValue) { held.fulfill() }
        let push = Task {
            await manager.slotWriter.push(settings: RecipeSettings(filmSimulation: .velvia), name: "On disk", toSlot: 2)
        }
        await fulfillment(of: [held], timeout: 10)

        let stored = try XCTUnwrap(CameraReportStore.loadLatest()?.pushes?.last, "written before the first write, not at the end")
        XCTAssertEqual(stored.slot, 2)
        XCTAssertFalse(stored.slotBefore?.isEmpty ?? true)

        await transport.releaseHeldWrite()
        _ = await push.value
    }

    func testAFinishedPushReplacesItsProvisionalEntry() async {
        let (manager, _) = await connect()
        let result = await manager.slotWriter.push(settings: RecipeSettings(filmSimulation: .velvia), name: "Done", toSlot: 2)
        XCTAssertEqual(result.outcome, .applied)
        XCTAssertEqual(manager.reports.report?.pushes?.count, 1, "one entry per push: the provisional one, finished in place")
        XCTAssertEqual(manager.reports.report?.pushes?.last?.outcome, .applied)
        XCTAssertFalse(manager.reports.report?.pushes?.last?.slotBefore?.isEmpty ?? true)
        XCTAssertNotEqual(manager.reports.report?.pushes?.last?.errorMessage, CameraCompatibilityReport.interruptedPushMessage)
    }

    // MARK: Trying again after a cut-off push

    private let filmSimulation = FujiPTP.PresetProp.filmSimulation.rawValue
    private var retried: RecipeSettings { RecipeSettings(filmSimulation: .velvia, sharpness: -2) }

    /// Pushes to C2 and ends the session at the sharpness write, after the film simulation landed.
    /// Returns what the slot held first, connected again to the same camera.
    private func cutOffAPushToC2() async throws -> (CameraServices, MockCameraTransport, CameraSlot) {
        let (manager, transport) = await connect()
        let original = try XCTUnwrap(manager.slotReader.slots.first { $0.index == 2 })
        let held = expectation(description: "the push is part-way")
        await transport.holdNextWrite(to: FujiPTP.PresetProp.sharpness.rawValue) { held.fulfill() }
        let push = Task { await manager.slotWriter.push(settings: retried, name: "Retried", toSlot: 2) }
        await fulfillment(of: [held], timeout: 10)
        await manager.connector.disconnect()
        await transport.releaseHeldWrite()
        _ = await push.value

        let now = await transport.storedProperty(filmSimulation, slot: 2)
        XCTAssertNotEqual(now, original.rawProperties[filmSimulation], "precondition: the slot holds a mix")
        await manager.connector.connectDemo(using: transport)
        XCTAssertEqual(manager.session.status, .connected)
        return (manager, transport, original)
    }

    /// The natural thing to do after a pulled cable. The second push finds the half-written mix, and
    /// an undo that put that back would have lost the user's recipe for good.
    func testUndoAfterARetryGoesBackToBeforeTheCutOffPush() async throws {
        try XCTSkipIf(CameraReportStore.latestURL == nil, "no App Group container in this test host")
        let (manager, transport, original) = try await cutOffAPushToC2()

        let again = await manager.slotWriter.push(settings: retried, name: "Retried", toSlot: 2)
        XCTAssertEqual(again.outcome, .applied, again.errorMessage ?? "")

        let bytes = try XCTUnwrap(manager.reports.history.lastPushPriorBytes(forSlot: 2))
        XCTAssertEqual(bytes, original.rawProperties)
        XCTAssertEqual(manager.reports.history.undoName(forSlot: 2), original.name)

        let restored = await manager.slotWriter.restore(bytes, name: manager.reports.history.undoName(forSlot: 2), toSlot: 2)
        XCTAssertEqual(restored.outcome, .applied, restored.errorMessage ?? "")
        let now = await transport.storedProperty(filmSimulation, slot: 2)
        XCTAssertEqual(now, original.rawProperties[filmSimulation])
    }

    /// A slot set up again on the camera after the cut-off push is the user's own work, and what
    /// the next push replaces.
    func testUndoAfterAChangeOnTheCameraGoesBackToThatChange() async throws {
        try XCTSkipIf(CameraReportStore.latestURL == nil, "no App Group container in this test host")
        let (manager, transport, _) = try await cutOffAPushToC2()
        let byHand = FujiEncoding.packU16(try XCTUnwrap(FujiEncoding.filmSimToByte[.astia]))
        try await transport.writeProperty(FujiPTP.Prop.slotSelector, FujiEncoding.packU16(2))
        try await transport.writeProperty(filmSimulation, byHand)

        _ = await manager.slotWriter.push(settings: retried, name: "Retried", toSlot: 2)

        XCTAssertEqual(manager.reports.history.lastPushPriorBytes(forSlot: 2)?[filmSimulation], byHand)
    }

    /// A push the camera refused at its select wrote nothing, so the push before it is still the
    /// one to undo.
    func testAPushThatWroteNothingKeepsTheUndoOfTheOneBefore() async throws {
        let (manager, transport) = await connect()
        let original = try XCTUnwrap(manager.slotReader.slots.first { $0.index == 2 })
        let first = await manager.slotWriter.push(settings: retried, name: "First", toSlot: 2)
        XCTAssertEqual(first.outcome, .applied, first.errorMessage ?? "")
        let elsewhere = await manager.slotWriter.push(settings: retried, name: "Other", toSlot: 1)
        XCTAssertEqual(elsewhere.outcome, .applied, elsewhere.errorMessage ?? "")

        await transport.ignoreNextWrite(to: FujiPTP.Prop.slotSelector)
        let refused = await manager.slotWriter.push(settings: .neutral, name: "Refused", toSlot: 2)
        XCTAssertEqual(refused.outcome, .notWritten, "precondition")

        XCTAssertEqual(manager.reports.history.lastPushPriorBytes(forSlot: 2), original.rawProperties)
        XCTAssertEqual(manager.reports.history.undoName(forSlot: 2), original.name)
    }
}
