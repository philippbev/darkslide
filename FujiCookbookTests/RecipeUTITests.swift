import XCTest
import SwiftData
import UniformTypeIdentifiers
@testable import FujiCookbook

/// Guards the one piece of app configuration that code and Info.plist must agree on without a
/// compiler checking it: a type declared in only one of the two places traps or resolves to a type
/// with no file extension, and recipe files stop opening in the app.
final class RecipeUTITests: XCTestCase {
    /// The entries of a type-declaration list in the built Info.plist, by identifier.
    private func declarations(_ key: String) throws -> [String: [String: Any]] {
        let list = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: key) as? [[String: Any]], key)
        return Dictionary(uniqueKeysWithValues: list.compactMap { entry in
            (entry["UTTypeIdentifier"] as? String).map { ($0, entry) }
        })
    }

    func testFilmcardExportsOnlyItsOwnType() throws {
        XCTAssertEqual(try Set(declarations("UTExportedTypeDeclarations").keys), ["cloud.bevier.filmcard.recipe"],
                       "the original's type belongs to the original app; two apps must not both export it")
        XCTAssertEqual(UTType.filmcardRecipe.identifier, "cloud.bevier.filmcard.recipe")
        XCTAssertTrue(UTType.filmcardRecipe.conforms(to: .json))
        XCTAssertEqual(UTType.filmcardRecipe.preferredFilenameExtension, RecipeExporter.fileExtension)
        XCTAssertEqual(UTType(filenameExtension: "filmcard", conformingTo: .json), .filmcardRecipe)
    }

    /// Files from Darkslide, earlier Filmcard builds and the original app.
    func testFujirecipeFilesStillBelongToATypeTheAppOpens() throws {
        XCTAssertEqual(try Set(declarations("UTImportedTypeDeclarations").keys), ["xyz.grovehouse.fujicookbook.recipe"])
        XCTAssertEqual(UTType(filenameExtension: "fujirecipe", conformingTo: .json), .fujiRecipe)
        XCTAssertTrue(UTType.importableRecipes.contains(.fujiRecipe))
    }

    func testTheAppRegistersAsAHandlerForEveryTypeItImports() throws {
        let documents = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: "CFBundleDocumentTypes") as? [[String: Any]])
        let handled = documents.flatMap { $0["LSItemContentTypes"] as? [String] ?? [] }
        XCTAssertEqual(Set(handled), Set(UTType.importableRecipes.map(\.identifier)))
    }

    /// The move from Darkslide: a backup saved with the old extension imports as before.
    @MainActor
    func testABackupWithTheOldExtensionImports() throws {
        let container = try ModelContainer(for: SharedModelStore.schema,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true,
                                                                              cloudKitDatabase: .none))
        let context = ModelContext(container)
        let recipe = Recipe(name: "Chrome Street", settings: RecipeSettings(filmSimulation: .classicChrome))
        context.insert(recipe)
        let data = try RecipePortability.encode(.backup(recipes: [recipe], chapters: [], includePhotos: true))
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Darkslide Backup \(UUID().uuidString).fujirecipe")
        try data.write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        let prepared = try RecipeImportPreparation.prepare(.file(url))
        XCTAssertEqual(prepared.recipes.map(\.recipe.name), ["Chrome Street"])
    }
}
