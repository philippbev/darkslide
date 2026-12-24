import Foundation
import SwiftData

/// Seven fixed places that map onto the camera's custom slots (C1–C{maxSlots}), each holding a
/// recipe or empty. A Chapter ("Roll" in the UI) is the unit the user can **save** and **push as a
/// whole** to the camera in one session. A push writes the filled places; an empty place leaves the
/// camera's slot as it is.
///
/// Read and edit the places through `slots`. Recipes are referenced by their stable `Recipe.uuid`
/// (not a SwiftData relationship) so the places are explicit and a Chapter degrades gracefully if a referenced recipe is later deleted
/// (the slot is simply shown as missing and skipped on push).
@Model
final class Chapter {
    /// The most custom banks any supported body has (C1–C7). Some bodies have fewer; see
    /// `slotsBeyond(_:)`.
    static let maxSlots = 7

    /// Not `.unique` (CloudKit forbids unique constraints). Defaults satisfy CloudKit's rule that
    /// every attribute be optional or defaulted; `init` sets real values.
    var uuid: UUID = UUID()
    var name: String = ""

    /// The recipes in the filled places, C1 first. At most `maxSlots`.
    var recipeUUIDs: [UUID] = []

    /// The place of each recipe in `recipeUUIDs`; empty when they sit from C1 up without a gap, as
    /// in every chapter stored before places could be empty. `ChapterSlots` reads the two together.
    var slotNumbers: [Int] = []

    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    init(uuid: UUID = UUID(),
         name: String,
         recipeUUIDs: [UUID] = [],
         createdAt: Date = Date(),
         updatedAt: Date = Date()) {
        self.uuid = uuid
        self.name = name
        self.recipeUUIDs = recipeUUIDs
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    convenience init(name: String, slots: ChapterSlots) {
        self.init(name: name)
        self.slots = slots
    }
}

extension Chapter {
    /// The chapter's places, C1–C{maxSlots}.
    var slots: ChapterSlots {
        get { ChapterSlots(recipeUUIDs: recipeUUIDs, slotNumbers: slotNumbers) }
        set {
            recipeUUIDs = newValue.recipeUUIDs
            slotNumbers = newValue.slotNumbers
        }
    }

    /// Applies `change` to the places, and counts as an edit only when one of them differs after it.
    func editSlots(_ change: (inout ChapterSlots) -> Void) {
        var edited = slots
        change(&edited)
        guard edited != slots else { return }
        slots = edited
        touch()
        modelContext?.saveNow()
    }

    /// Takes the name as typed into a field; blank keeps the old one.
    func rename(to typed: String) {
        let trimmed = typed.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, trimmed != name else { return }
        name = trimmed
        touch()
        modelContext?.saveNow()
    }

    /// slot index (1-based) → recipe uuid, for handing straight to the push flow. Empty places
    /// aren't in it, so a push leaves those slots alone.
    var slotAssignments: [Int: UUID] { slots.assignments }

    /// The slots (1-based) a push to a body with `slotCount` banks leaves behind: an X-M5 has four,
    /// so a seven-recipe chapter loses C5–C7.
    func slotsBeyond(_ slotCount: Int) -> [Int] {
        slots.filled.filter { $0 > slotCount }
    }

    /// "C7", "C6 and C7", "C5–C7", and "C4, C5 and C7" where an empty place breaks the run.
    /// Takes the slots in ascending order, as `slotsBeyond` gives them.
    static func slotRunLabel(_ slots: [Int]) -> String {
        guard let first = slots.first, let last = slots.last else { return "" }
        switch slots.count {
        case 1: return "C\(first)"
        case 2: return "C\(first) and C\(last)"
        default:
            guard last - first == slots.count - 1 else {
                return "\(slots.dropLast().map { "C\($0)" }.joined(separator: ", ")) and C\(last)"
            }
            return "C\(first)–C\(last)"
        }
    }

    func touch() { updatedAt = Date() }
}
