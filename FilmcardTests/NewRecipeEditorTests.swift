import XCTest
import SwiftData
@testable import Filmcard

/// A new recipe reaches the library when it is saved, not when its editor opens. Stored any earlier,
/// it stays behind as an empty "New Recipe" when the app ends before Save or Cancel.
@MainActor
final class NewRecipeEditorTests: XCTestCase {
    private func makeContext() throws -> ModelContext {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return ModelContext(try ModelContainer(for: SharedModelStore.schema, configurations: configuration))
    }

    func testANewRecipeIsStoredOnlyBySave() throws {
        let context = try makeContext()
        let recipe = Recipe(name: "New Recipe")
        _ = RecipeEditorView(recipe: recipe, isNew: true)
        var draft = RecipeDraft(from: recipe)
        draft.name = "Harbour"
        let photo = PhotoDraft(id: UUID(), full: Data([1]), thumbnail: Data([2]), existing: nil)
        try context.save()
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Recipe>()), 0)
        XCTAssertTrue(recipe.isGoneFromStore, "an open editor holds a recipe the store doesn't know")

        RecipeEditorView.commit(draft, photos: [photo], to: recipe, isNew: true, in: context)

        let stored = try ModelContext(context.container).fetch(FetchDescriptor<Recipe>())
        XCTAssertEqual(stored.map(\.name), ["Harbour"])
        XCTAssertEqual(stored.first?.sortedPhotos.map(\.imageData), [Data([1])])
    }

    func testSavingAnExistingRecipeAddsNoSecondOne() throws {
        let context = try makeContext()
        let recipe = Recipe(name: "Old")
        context.insert(recipe)
        try context.save()
        var draft = RecipeDraft(from: recipe)
        draft.name = "Renamed"

        RecipeEditorView.commit(draft, photos: [], to: recipe, isNew: false, in: context)

        XCTAssertEqual(try context.fetch(FetchDescriptor<Recipe>()).map(\.name), ["Renamed"])
    }
}
