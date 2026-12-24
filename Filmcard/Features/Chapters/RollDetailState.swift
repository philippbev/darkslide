import SwiftUI
import SwiftData

/// What the user has under way in an open roll: the place on show, a pick, a new name, a load.
///
/// Held by the Rolls screen, not by the detail, for the reason given at `RecipeDetailSheets`.
struct RollDetailState {
    /// The place the card shows; nil until the user picks one (`RollSummary.selection`).
    var chosenSlot: Int?
    /// The place the open recipe picker fills.
    var pickerTarget: Identified<Int>?
    var showingRename = false
    var newName = ""
    var showingLoad = false
}

extension View {
    /// Presents what the detail of `roll` asks for. Goes on a view whose identity doesn't depend on
    /// the width.
    func rollDetailPresentations(for roll: Chapter?, state: Binding<RollDetailState>) -> some View {
        modifier(RollDetailPresentations(roll: roll, state: state))
    }
}

private struct RollDetailPresentations: ViewModifier {
    let roll: Chapter?
    @Binding var state: RollDetailState
    @Query(Recipe.listFetch(sortBy: [SortDescriptor(\Recipe.name)])) private var allRecipes: [Recipe]

    /// Recipes not already in this roll, offered by the picker.
    private var availableRecipes: [Recipe] {
        let used = Set(roll?.recipeUUIDs ?? [])
        return allRecipes.filter { !used.contains($0.uuid) }
    }

    func body(content: Content) -> some View {
        content
            .sheet(item: $state.pickerTarget) { target in
                RecipePickerSheet(title: "Recipe for C\(target.value)",
                                  choices: availableRecipes.map(RecipeChoice.init),
                                  mode: .single,
                                  emptyMessage: allRecipes.isEmpty ? "Your library has no recipes yet."
                                                                   : "Every recipe is already in this roll.") { picked in
                    guard case .library(let uuid)? = picked.first else { return }
                    roll?.editSlots { $0[target.value] = uuid }
                }
            }
            .sheet(isPresented: $state.showingLoad) {
                NavigationStack {
                    PushView(preselectedRecipe: nil, preassignedSlots: roll?.slotAssignments ?? [:])
                }
            }
            .alert("Rename Roll", isPresented: $state.showingRename) {
                TextField("Roll Name", text: $state.newName)
                Button("Cancel", role: .cancel) {}
                Button("Rename") { roll?.rename(to: state.newName) }
            }
    }
}
