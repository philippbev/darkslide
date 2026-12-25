import SwiftUI

/// A list and the detail of the item chosen in it, in one `NavigationSplitView` at every width: side
/// by side where there is room, a list that pushes its detail where there isn't.
///
/// One view for both, because the width changes while the app is in use: an iPhone Duo opens and
/// closes, an iPad window is resized. Two layouts swapped by size class lose the open item and
/// whatever its view holds, an editor with unsaved edits included.
///
/// Choose an item by setting the selection behind `detail` and `compactColumn` to `.detail`; going
/// back in a narrow window sets `compactColumn` to `.sidebar` and leaves the selection alone.
struct ListDetailSplit<Column: View, Detail: View>: View {
    @Binding var compactColumn: NavigationSplitViewColumn
    /// Whether the chosen item still exists. When it goes, a narrow window returns to the list.
    let hasSelection: Bool
    @ViewBuilder let column: Column
    @ViewBuilder let detail: Detail

    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        // Balanced + visible-at-launch so the list shares the screen with the detail even on the
        // narrowest iPads (mini portrait) instead of hiding behind the sidebar toggle.
        NavigationSplitView(columnVisibility: $columnVisibility, preferredCompactColumn: $compactColumn) {
            column
                .navigationSplitViewColumnWidth(min: 320, ideal: 380)
                // iPadOS 26 floats this toggle as its own glass capsule at the column boundary,
                // right where the sidebar-adaptable tab pill sits — so it ends up covered and
                // untappable. It's also redundant here: `columnVisibility` is pinned to `.all` on
                // purpose (see above), and the tab pill has its own sidebar control.
                .toolbar(removing: .sidebarToggle)
        } detail: {
            detail
        }
        .navigationSplitViewStyle(.balanced)
        // The split view stays inside the safe area, so on iPad the white of the tab behind it would
        // show above it, behind the status bar and the tab bar.
        .background(DSColor.background.ignoresSafeArea())
        .onChange(of: hasSelection) { _, exists in
            if !exists { compactColumn = .sidebar }
        }
        // On the container, so the toolbar and the swipe actions pick it up.
        .tint(DSColor.signalText)
    }
}
