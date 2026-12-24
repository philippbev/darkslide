import XCTest
@testable import FujiCookbook

/// What the Darkroom says about the camera, and the one step its develop bar names next.
final class DarkroomScreenTests: XCTestCase {

    // MARK: The CAMERA field

    private func field(_ status: CameraSession.Status, isConnected: Bool = true,
                       canConvert: Bool = true) -> DarkroomCameraField {
        DarkroomCameraField(status: status, isConnected: isConnected, canConvert: canConvert, cameraName: "X100VI")
    }

    func testTheLEDIsLitOnlyWhenADevelopCouldStart() {
        XCTAssertTrue(field(.connected).isLit)
        XCTAssertFalse(field(.disconnected, isConnected: false).isLit)
        XCTAssertFalse(field(.connecting, isConnected: false).isLit)
        XCTAssertFalse(field(.working("Reading slots…")).isLit)
        XCTAssertFalse(field(.connected, canConvert: false).isLit)
    }

    /// The Darkroom can do nothing about a failed attempt, so it reads as no camera.
    func testAFailedAttemptReadsAsNoCamera() {
        XCTAssertEqual(field(.failed("No answer"), isConnected: false), .noCamera)
    }

    func testACameraThatCannotConvertSaysSo() {
        let unsupported = field(.connected, canConvert: false)
        XCTAssertEqual(unsupported.value, "X100VI")
        XCTAssertEqual(unsupported.note, "RAW conversion isn't available for X100VI.")
        XCTAssertNil(field(.connected).note)
    }

    func testAnUncountedHistoryIsNotShownAsEmpty() {
        XCTAssertEqual(DarkroomHeader.fields(camera: .noCamera, resultCount: nil).last?.value, "—")
        XCTAssertEqual(DarkroomHeader.fields(camera: .noCamera, resultCount: 0).last?.value, "0")
    }

    // MARK: The develop bar

    private func action(isDeveloping: Bool = false, files: Int = 1, recipes: Int = 1, isResultPending: Bool = false,
                        isConnected: Bool = true, canConvert: Bool = true) -> DevelopActionState {
        DevelopActionState(isDeveloping: isDeveloping, fileCount: files, recipeCount: recipes,
                           isResultPending: isResultPending, isConnected: isConnected, canConvert: canConvert,
                           cameraName: "X100VI")
    }

    /// Files and a recipe can be picked without a camera, so they are asked for first.
    func testTheBarAsksForFilesThenARecipeThenTheCamera() {
        XCTAssertEqual(action(files: 0, recipes: 0, isConnected: false, canConvert: false), .needsFiles)
        XCTAssertEqual(action(recipes: 0, isConnected: false, canConvert: false), .needsRecipe)
        XCTAssertEqual(action(isConnected: false, canConvert: false), .notConnected)
        XCTAssertEqual(action(), .ready(camera: "X100VI"))
    }

    func testNothingStartsWhileDevelopingOrBeforeATestResultIsSaved() {
        XCTAssertEqual(action(isDeveloping: true), .developing)
        XCTAssertEqual(action(isResultPending: true), .resultPending)
        XCTAssertEqual(action(canConvert: false), .unavailable(camera: "X100VI"))
    }

    func testTheReadyLineNamesTheJob() {
        XCTAssertEqual(action().status(job: DevelopActionState.job(fileCount: 1, recipeCount: nil, fullSize: true)),
                       "X100VI   1 file   Full size")
        XCTAssertEqual(DevelopActionState.job(fileCount: 3, recipeCount: 2, fullSize: false),
                       "3 files × 2 recipes   Preview size")
    }
}
