import SwiftUI

/// What a recipe's detail opens over itself and must not lose: the editor with its unsaved edits and
/// a load onto the camera that may be running.
///
/// Held and presented by the screen around the detail rather than by the detail: `NavigationSplitView`
/// rebuilds its columns' content when an iPhone Duo folds or a window is resized, and a sheet
/// presented from inside starts over with it.
struct RecipeDetailSheets {
    var editing: Identified<Recipe>?
    var loading: Identified<Recipe>?
}

extension View {
    /// Presents what a `RecipeDetailView` inside this view asks for. Goes on a view whose identity
    /// doesn't depend on the width.
    func recipeDetailSheets(_ sheets: Binding<RecipeDetailSheets>) -> some View {
        self
            .sheet(item: sheets.editing) { target in
                NavigationStack { RecipeEditorView(recipe: target.value, isNew: false) }
            }
            .sheet(item: sheets.loading) { target in
                NavigationStack { PushView(preselectedRecipe: target.value) }
            }
    }
}
