import Foundation

/// What the Rolls screens say about a roll's places, worked out apart from the views so it can be
/// tested.
enum RollSummary {
    static let missingRecipe = "Missing recipe"

    /// "3/7": places that hold a recipe, a deleted one included, of all places.
    static func count(_ slots: ChapterSlots) -> String { "\(slots.filled.count)/\(Chapter.maxSlots)" }

    /// The recipes' names, C1 first. `name` gives nil for a recipe that is no longer in the library.
    static func names(_ slots: ChapterSlots, name: (UUID) -> String?) -> String {
        guard !slots.isEmpty else { return "No recipes yet" }
        return slots.recipeUUIDs.map { name($0) ?? missingRecipe }.joined(separator: ", ")
    }

    /// The film strip's frames, C1 to C7. `recipe` gives nil for one that is no longer in the library.
    static func frames(_ slots: ChapterSlots, recipe: (UUID) -> DSFilmFrame.Recipe?) -> [DSFilmFrame] {
        ChapterSlots.range.map { slot in
            guard let id = slots[slot] else { return DSFilmFrame(slot: slot, content: .empty) }
            return DSFilmFrame(slot: slot, content: recipe(id).map { .recipe($0) } ?? .missing(missingRecipe))
        }
    }

    /// The place the detail shows: the chosen one, else the first that holds a recipe, else C1.
    static func selection(_ chosen: Int?, in slots: ChapterSlots) -> Int {
        chosen ?? slots.filled.first ?? ChapterSlots.range.lowerBound
    }

    /// Why the camera lacks some of the roll's places, or nil when it has them all.
    static func fitNote(leftOut: [Int], cameraName: String, slotCount: Int, isConnected: Bool) -> String? {
        guard !leftOut.isEmpty else { return nil }
        let camera = "The \(cameraName)\(isConnected ? "" : " you last connected")"
        return "\(camera) has \(slotCount) custom slots, so \(Chapter.slotRunLabel(leftOut)) \(leftOut.count == 1 ? "is" : "are") left out when you load this roll."
    }
}
