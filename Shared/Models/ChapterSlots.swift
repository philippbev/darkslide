import Foundation

/// What sits in each of a roll's fixed places, C1–C{maxSlots}: a recipe's `uuid`, or nothing.
///
/// A place keeps its number whatever happens to the others, because the number is the camera's
/// custom slot: emptying C2 must not move the recipe in C3, or the next push writes it to C2.
///
/// Stored and shared as two parallel lists, `recipeUUIDs` and `slotNumbers`, so a roll or a file
/// from before places could be empty still reads: without slot numbers the recipes sit from C1 up.
struct ChapterSlots: Equatable {
    static let range = 1...Chapter.maxSlots

    private var recipeBySlot: [Int: UUID] = [:]

    init() {}

    /// Slots outside `range` are dropped.
    init(_ recipeBySlot: [Int: UUID]) {
        self.recipeBySlot = recipeBySlot.filter { Self.range.contains($0.key) }
    }

    /// Slot numbers that don't fit the recipes (another count, a number twice or out of range) are
    /// ignored as a whole. An older version of the app that edits a synced roll changes the recipes
    /// and leaves the numbers as they were, and half-applied numbers would guess at places.
    init(recipeUUIDs: [UUID], slotNumbers: [Int]?) {
        let numbers = slotNumbers ?? []
        let fits = numbers.count == recipeUUIDs.count
            && Set(numbers).count == numbers.count
            && numbers.allSatisfy(Self.range.contains)
        let used = fits ? numbers : Array(recipeUUIDs.indices.map { $0 + 1 })
        self.init(Dictionary(uniqueKeysWithValues: zip(used, recipeUUIDs)))
    }

    /// The recipe in a place; nil when it is empty. Writing outside `range` does nothing.
    subscript(slot: Int) -> UUID? {
        get { recipeBySlot[slot] }
        set {
            guard Self.range.contains(slot) else { return }
            recipeBySlot[slot] = newValue
        }
    }

    /// The two places trade what they hold, an empty one included.
    mutating func swap(_ first: Int, _ second: Int) {
        guard Self.range.contains(first), Self.range.contains(second) else { return }
        (recipeBySlot[first], recipeBySlot[second]) = (recipeBySlot[second], recipeBySlot[first])
    }

    var isEmpty: Bool { recipeBySlot.isEmpty }

    /// The places that hold a recipe, C1 first.
    var filled: [Int] { recipeBySlot.keys.sorted() }

    var assignments: [Int: UUID] { recipeBySlot }

    /// The recipes, C1 first, without the gaps.
    var recipeUUIDs: [UUID] { filled.compactMap { recipeBySlot[$0] } }

    /// The place of each recipe in `recipeUUIDs`. Empty when they sit from C1 up without a gap:
    /// the order alone says it, and such a roll is stored and shared as it always was.
    var slotNumbers: [Int] {
        let slots = filled
        return slots == slots.indices.map { $0 + 1 } ? [] : slots
    }

    /// The same places with each recipe replaced; a place whose recipe maps to nil is emptied.
    func mapRecipes(_ transform: (UUID) -> UUID?) -> ChapterSlots {
        ChapterSlots(recipeBySlot.compactMapValues(transform))
    }
}
