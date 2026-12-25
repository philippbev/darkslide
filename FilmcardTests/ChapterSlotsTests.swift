import XCTest
import SwiftData
@testable import Filmcard

/// A roll's places are the camera's custom slots, so a recipe must stay in the place it was put in:
/// whatever happens to the others, through the store, and up to what a push writes.
@MainActor
final class ChapterSlotsTests: XCTestCase {
    private let a = UUID(), b = UUID(), c = UUID()

    // MARK: Editing

    func testRemovingARecipeLeavesTheOthersInPlace() {
        var slots = ChapterSlots(recipeUUIDs: [a, b, c], slotNumbers: nil)
        slots[2] = nil
        XCTAssertEqual(slots.assignments, [1: a, 3: c])
    }

    func testSwappingTouchesOnlyTheTwoPlaces() {
        var slots = ChapterSlots(recipeUUIDs: [a, b, c], slotNumbers: nil)
        slots.swap(1, 3)
        XCTAssertEqual(slots.assignments, [1: c, 2: b, 3: a])
    }

    func testSwappingWithAnEmptyPlaceMovesTheRecipe() {
        var slots = ChapterSlots(recipeUUIDs: [a, b], slotNumbers: nil)
        slots.swap(1, 7)
        XCTAssertEqual(slots.assignments, [2: b, 7: a])
    }

    func testPlacesOutsideTheRangeAreIgnored() {
        var slots = ChapterSlots([0: a, 3: b, 8: c])
        slots[9] = a
        slots.swap(3, 8)
        XCTAssertEqual(slots.assignments, [3: b])
    }

    // MARK: Stored form

    func testAChapterStoredWithoutSlotNumbersReadsFromC1Up() {
        XCTAssertEqual(Chapter(name: "Old", recipeUUIDs: [a, b, c]).slotAssignments, [1: a, 2: b, 3: c])
    }

    func testPlacesWithoutGapsAreStoredAsBefore() {
        let chapter = Chapter(name: "Full", slots: ChapterSlots([1: a, 2: b]))
        XCTAssertEqual(chapter.recipeUUIDs, [a, b])
        XCTAssertEqual(chapter.slotNumbers, [])
    }

    func testGapsSurviveTheStore() throws {
        let container = try ModelContainer(for: SharedModelStore.schema,
                                          configurations: ModelConfiguration(isStoredInMemoryOnly: true,
                                                                             cloudKitDatabase: .none))
        let writing = ModelContext(container)
        writing.insert(Chapter(name: "Gaps", slots: ChapterSlots([2: a, 5: b])))
        try writing.save()

        let stored = try XCTUnwrap(ModelContext(container).fetch(FetchDescriptor<Chapter>()).first)
        XCTAssertEqual(stored.recipeUUIDs, [a, b])
        XCTAssertEqual(stored.slotAssignments, [2: a, 5: b])
    }

    /// An older version that syncs the same library adds a recipe without knowing the numbers.
    func testSlotNumbersThatDontFitTheRecipesAreIgnored() {
        for numbers in [[1, 3], [1, 3, 3], [1, 3, 8], [0, 1, 2]] {
            XCTAssertEqual(ChapterSlots(recipeUUIDs: [a, b, c], slotNumbers: numbers).assignments,
                           [1: a, 2: b, 3: c], "\(numbers)")
        }
    }

    // MARK: Reading from and writing to the camera

    /// `CameraImportView` fills the places by camera slot.
    func testReadingC1AndC3GivesC1AndC3() {
        var slots = ChapterSlots()
        slots[1] = a
        slots[3] = c
        XCTAssertEqual(Chapter(name: "Read", slots: slots).slotAssignments, [1: a, 3: c])
    }

    /// The demo camera holds a setting in C1 and C2 only, and the app refuses to write a slot it
    /// can't read back first, so the roll fills C2 and leaves C1 empty.
    func testAPushWritesOnlyTheFilledPlaces() async {
        var faults = MockCameraFaults()
        faults.isInstant = true
        let transport = MockCameraTransport(faults: faults)
        let manager = CameraServices()
        await manager.connector.connectDemo(using: transport)
        let sim = FujiPTP.PresetProp.filmSimulation.rawValue
        let nameBefore = await transport.storedProperty(FujiPTP.Prop.presetName, slot: 1)
        let simBefore = await transport.storedProperty(sim, slot: 1)
        XCTAssertNotNil(simBefore, "C1 must hold something for this to prove anything")

        let chapter = Chapter(name: "Gaps", slots: ChapterSlots([2: a]))
        let batch = chapter.slotAssignments.keys.sorted().map {
            (settings: RecipeSettings(filmSimulation: .classicNeg), name: "Roll C\($0)", slot: $0)
        }
        let results = await manager.slotWriter.pushBatch(batch)

        XCTAssertEqual(results.map(\.slot), [2])
        XCTAssertEqual(results.map(\.outcome), [.applied])
        let nameAfter = await transport.storedProperty(FujiPTP.Prop.presetName, slot: 1)
        let simAfter = await transport.storedProperty(sim, slot: 1)
        XCTAssertEqual(nameAfter, nameBefore, "C1 is empty in the roll, so the camera's C1 stays")
        XCTAssertEqual(simAfter, simBefore)
    }

    // MARK: Editing a stored roll

    func testAnEditThatChangesNothingDoesNotCountAsOne() {
        let chapter = Chapter(name: "Gaps", slots: ChapterSlots([2: a]))
        chapter.updatedAt = .distantPast
        chapter.editSlots { $0[2] = self.a }
        chapter.rename(to: "  Gaps ")
        chapter.rename(to: "   ")
        XCTAssertEqual(chapter.name, "Gaps")
        XCTAssertEqual(chapter.updatedAt, .distantPast)
    }

    func testEditsReachTheRollAndItsDate() {
        let chapter = Chapter(name: "Gaps", slots: ChapterSlots([2: a]))
        chapter.updatedAt = .distantPast
        chapter.editSlots { $0[5] = self.b }
        XCTAssertEqual(chapter.slots, ChapterSlots([2: a, 5: b]))
        XCTAssertGreaterThan(chapter.updatedAt, .distantPast)

        chapter.updatedAt = .distantPast
        chapter.rename(to: " Winter ")
        XCTAssertEqual(chapter.name, "Winter")
        XCTAssertGreaterThan(chapter.updatedAt, .distantPast)
    }

    /// A deleted roll's or recipe's stored properties can't be read, so views ask this first.
    func testAModelIsGoneOnceItsDeletionIsSaved() throws {
        let container = try ModelContainer(for: SharedModelStore.schema,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        // A context doesn't keep its container alive.
        defer { withExtendedLifetime(container) {} }
        let context = ModelContext(container)
        let chapter = Chapter(name: "Gaps", slots: ChapterSlots([2: a]))
        let recipe = Recipe(name: "Natura")
        context.insert(chapter)
        context.insert(recipe)
        try context.save()
        XCTAssertFalse(chapter.isGoneFromStore)
        XCTAssertFalse(recipe.isGoneFromStore)

        context.autosaveEnabled = false
        context.deleteNow([chapter, recipe])
        XCTAssertTrue(chapter.isGoneFromStore)
        XCTAssertTrue(recipe.isGoneFromStore)

        // A second context sees only what was saved, as the next launch does.
        let nextLaunch = ModelContext(container)
        XCTAssertEqual(try nextLaunch.fetchCount(FetchDescriptor<Chapter>()), 0)
        XCTAssertEqual(try nextLaunch.fetchCount(FetchDescriptor<Recipe>()), 0)
    }

    /// Autosave takes ten seconds and more, and an app force-quit before that lost the change.
    func testAFavoriteAndARollEditAreSavedAtOnce() throws {
        let container = try ModelContainer(for: SharedModelStore.schema,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        defer { withExtendedLifetime(container) {} }
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let chapter = Chapter(name: "Gaps", slots: ChapterSlots([2: a]))
        let recipe = Recipe(name: "Natura")
        context.insert(chapter)
        context.insert(recipe)
        try context.save()

        recipe.toggleFavorite()
        let afterFavorite = ModelContext(container)
        XCTAssertEqual(try afterFavorite.fetch(FetchDescriptor<Recipe>()).map(\.isFavorite), [true])

        chapter.editSlots { $0.swap(2, 5) }
        let afterSwap = ModelContext(container)
        XCTAssertEqual(try afterSwap.fetch(FetchDescriptor<Chapter>()).map(\.slotAssignments), [[5: a]])

        chapter.rename(to: "Winter")
        let afterRename = ModelContext(container)
        XCTAssertEqual(try afterRename.fetch(FetchDescriptor<Chapter>()).map(\.name), ["Winter"])
    }

    // MARK: What the screens say

    func testSummaryCountsAndNamesInSlotOrder() {
        let slots = ChapterSlots([5: b, 2: a, 7: c])
        let names = [a: "Acros Pro", b: "Natura"]
        XCTAssertEqual(RollSummary.count(slots), "3/7")
        XCTAssertEqual(RollSummary.names(slots) { names[$0] }, "Acros Pro, Natura, Missing recipe")
        XCTAssertEqual(RollSummary.names(ChapterSlots()) { names[$0] }, "No recipes yet")
    }

    func testTheFilmHasAFrameForEveryPlace() {
        let acros = DSFilmFrame.Recipe(name: "Acros Pro", simulation: .acros, objectNumber: "034")
        let frames = RollSummary.frames(ChapterSlots([2: a, 7: c])) { $0 == a ? acros : nil }
        XCTAssertEqual(frames.map(\.slotLabel), ["C1", "C2", "C3", "C4", "C5", "C6", "C7"])
        XCTAssertEqual(frames.map(\.title),
                       ["Empty", "Acros Pro", "Empty", "Empty", "Empty", "Empty", "Missing recipe"])
        XCTAssertEqual(frames[1].detail, FilmSimulation.acros.displayName)
        XCTAssertEqual(frames[1].objectNumber, "034")
        XCTAssertNil(frames[6].objectNumber, "a missing recipe has no number to show")
    }

    func testAFrameReadsItsPlaceNameAndSimulation() {
        let recipe = DSFilmFrame.Recipe(name: "Natura", simulation: .classicNeg, objectNumber: "001")
        XCTAssertEqual(DSFilmFrame(slot: 3, content: .recipe(recipe)).accessibilityLabel,
                       "Slot C3, Natura, \(FilmSimulation.classicNeg.displayName)")
        XCTAssertEqual(DSFilmFrame(slot: 4, content: .empty).accessibilityLabel, "Slot C4, Empty")
    }

    func testTheDetailOpensOnTheFirstFilledPlace() {
        XCTAssertEqual(RollSummary.selection(nil, in: ChapterSlots([4: a, 6: b])), 4)
        XCTAssertEqual(RollSummary.selection(nil, in: ChapterSlots()), 1)
        XCTAssertEqual(RollSummary.selection(2, in: ChapterSlots([4: a])), 2, "an empty place can be chosen")
    }

    func testFitNoteNamesTheMissingSlots() {
        XCTAssertNil(RollSummary.fitNote(leftOut: [], cameraName: "X100VI", slotCount: 7, isConnected: true))
        XCTAssertEqual(RollSummary.fitNote(leftOut: [5, 7], cameraName: "X-M5", slotCount: 4, isConnected: false),
                       "The X-M5 you last connected has 4 custom slots, so C5 and C7 are left out when you load this roll.")
    }
}
