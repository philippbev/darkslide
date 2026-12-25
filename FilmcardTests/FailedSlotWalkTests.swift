import XCTest
@testable import Filmcard

/// A slot walk that fails leaves the slot count unknown, and the app says so rather than falling
/// back to the registry's assumption: no slot range on the Camera card, and no push, which would
/// offer a four-bank X-M5 seven slots to choose from. Push comes back with the next walk that
/// finishes.
@MainActor
final class FailedSlotWalkTests: XCTestCase {

    override func setUp() {
        super.setUp()
        CameraReportStore.deleteLatest()
    }

    private func connect(_ faults: MockCameraFaults, to existing: CameraServices? = nil) async -> CameraServices {
        let manager = existing ?? CameraServices()
        var faults = faults
        faults.isInstant = true
        await manager.connector.connectDemo(using: MockCameraTransport(faults: faults))
        return manager
    }

    func testAFailedWalkClaimsNoSlotCount() async {
        let m = await connect(.busyXM5)

        XCTAssertEqual(m.slotReader.walk, .failed)
        XCTAssertEqual(m.slotReader.effectiveSlotCount, 0, "not the registry's seven")
        XCTAssertNil(m.slotReader.probedSlotCount)
    }

    func testAFailedWalkBlocksPushAndSaysWhy() async throws {
        let m = await connect(.busyXM5)

        XCTAssertTrue(m.session.canPush, "precondition: the X-M5 is a body the app writes to")
        XCTAssertFalse(m.slotWriter.canPush)
        let reason = try XCTUnwrap(m.slotWriter.pushBlockReason)
        XCTAssertTrue(reason.contains("slots couldn't be read"), reason)
    }

    func testAFinishedWalkOffersWhatItFound() async {
        let m = await connect(.xM5)

        XCTAssertEqual(m.slotReader.walk, .finished(slotCount: 4))
        XCTAssertEqual(m.slotReader.effectiveSlotCount, 4)
        XCTAssertTrue(m.slotWriter.canPush)
        XCTAssertNil(m.slotWriter.pushBlockReason)
    }

    /// The block belongs to the walk that failed, not to the body: the next connect walks again,
    /// and a walk that finishes lifts it.
    func testTheNextFinishedWalkLiftsTheBlock() async {
        let m = await connect(.busyXM5)
        XCTAssertFalse(m.slotWriter.canPush, "precondition")

        await m.connector.disconnect()
        _ = await connect(.xM5, to: m)

        XCTAssertEqual(m.slotReader.walk, .finished(slotCount: 4))
        XCTAssertTrue(m.slotWriter.canPush)
    }

    /// A body the registry blocks keeps its own reason, whatever the walk did.
    func testABodyThatTakesNoWritesKeepsItsOwnReason() async {
        let m = await connect(.noSlotProtocolBody)

        XCTAssertFalse(m.slotWriter.canPush)
        XCTAssertEqual(m.slotWriter.pushBlockReason, m.session.pushBlockReason)
    }

    // MARK: A walk that breaks down after C1

    /// A select that times out or meets a busy body at C4 doesn't say the body ends at C3. Counted
    /// as an answer, it would leave the app connected with three slots, a backup that looks whole
    /// and misses four, and Rolls that stop at C3.
    func testASelectWithoutAnAnswerPartWayFailsTheWalk() async {
        for error in [CameraError.timeout, .ptpError(code: FujiPTP.responseDeviceBusy), .ptpError(code: 0x2003)] {
            let m = await connect(MockCameraFaults(productName: "FUJIFILM X100VI", selectErrors: [4: error]))

            XCTAssertEqual(m.slotReader.walk, .failed, "\(error)")
            XCTAssertNil(m.slotReader.probedSlotCount, "\(error)")
            XCTAssertFalse(m.slotWriter.canPush, "\(error)")
            XCTAssertNil(m.slotReader.slotBackup, "no backup of three slots out of seven: \(error)")
            guard case .failed(let message) = m.session.status else {
                XCTFail("\(error): got \(m.session.status)"); continue
            }
            XCTAssertTrue(message.contains("C4"), message)
        }
    }

    /// The select was taken and the read that checks it wasn't answered, which is not the camera
    /// saying it stayed on another slot.
    func testABusyReadBackPartWayFailsTheWalk() async {
        let transport = MockCameraTransport(faults: MockCameraFaults(productName: "FUJIFILM X100VI", isInstant: true))
        // The selector is read once before the walk, then after each select.
        for _ in 0..<3 { await transport.queueRead(.normal, for: FujiPTP.Prop.slotSelector) }
        await transport.queueRead(.response(FujiPTP.responseDeviceBusy), for: FujiPTP.Prop.slotSelector)
        let m = CameraServices()
        await m.connector.connectDemo(using: transport)

        XCTAssertEqual(m.slotReader.walk, .failed)
        XCTAssertFalse(m.slotWriter.canPush)
    }
}
