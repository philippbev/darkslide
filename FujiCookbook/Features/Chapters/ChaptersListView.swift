import SwiftUI
import SwiftData

/// Browse, create, and delete Chapters — a recipe or nothing for each of the camera's custom slots,
/// pushed in one go. Fully usable offline; pushing happens from a chapter's detail.
struct ChaptersListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Query(sort: \Chapter.updatedAt, order: .reverse) private var chapters: [Chapter]
    @Query(Recipe.listFetch()) private var recipes: [Recipe]

    /// The phone stack's pushes, as values, so a new roll can open on its own places.
    @State private var path: [Chapter] = []
    @State private var showingNewRoll = false
    @State private var newRollName = ""
    @State private var splitSelection: PersistentIdentifier?
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    private var isSplit: Bool { horizontalSizeClass == .regular }

    /// Fast lookup from a recipe's stable uuid to the recipe, for slot summaries.
    private var recipesByUUID: [UUID: Recipe] {
        Dictionary(recipes.map { ($0.uuid, $0) }, uniquingKeysWith: { a, _ in a })
    }

    var body: some View {
        if isSplit {
            // Balanced + visible-at-launch so the list shares the screen with the detail even on
            // the narrowest iPads (mini portrait) instead of hiding behind the sidebar toggle.
            NavigationSplitView(columnVisibility: $columnVisibility) {
                chaptersColumn
                    .navigationSplitViewColumnWidth(min: 320, ideal: 380)
                    // iPadOS 26 hides this toggle under the tab pill; see LibraryView.
                    .toolbar(removing: .sidebarToggle)
            } detail: {
                detailColumn
            }
            .navigationSplitViewStyle(.balanced)
        } else {
            NavigationStack(path: $path) {
                chaptersColumn
            }
        }
    }

    @ViewBuilder
    private var detailColumn: some View {
        if let id = splitSelection, let chapter = chapters.first(where: { $0.persistentModelID == id }) {
            // Per roll, so the place chosen in one roll isn't the one shown in the next.
            NavigationStack { ChapterDetailView(chapter: chapter) }
                .id(id)
        } else {
            ContentUnavailableView {
                Label("Select a Roll", systemImage: "film")
            } description: {
                Text("Pick a roll on the left to see its slots.")
            }
            .background(DSColor.background.ignoresSafeArea())
        }
    }

    private var chaptersColumn: some View {
        Group {
            if chapters.isEmpty {
                emptyState
            } else {
                chapterList
            }
        }
        .background(DSColor.background.ignoresSafeArea())
        .navigationTitle("Rolls")
        .settingsToolbarItem()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { askForName() } label: { Label("New Roll", systemImage: "plus") }
            }
        }
        .navigationDestination(for: Chapter.self) { ChapterDetailView(chapter: $0) }
        // Two devices that each seeded a new library meet with two starter rolls once they sync.
        .onChange(of: starterRollCopyCount, initial: true) { _, count in
            if count > 1 { collapseStarterCopies() }
        }
        .alert("New Roll", isPresented: $showingNewRoll) {
            TextField(Self.defaultName, text: $newRollName)
            Button("Cancel", role: .cancel) {}
            Button("Create") { createChapter() }
        } message: {
            Text("Next, tap a slot to put a recipe in it.")
        }
    }

    private var chapterList: some View {
        // Built once per body pass: `recipesByUUID` walks the whole library, and reading it in each
        // card would rebuild it per row.
        let byUUID = recipesByUUID
        return List {
            ForEach(chapters) { chapter in
                chapterCard(for: chapter, recipesByUUID: byUUID)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: DSSpacing.s, leading: DSSpacing.screenMargin,
                                              bottom: DSSpacing.s, trailing: DSSpacing.screenMargin))
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) { modelContext.delete(chapter) } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
        }
        .listStyle(.plain)
        .paperBackground()
    }

    /// One chapter card row — stack layout navigates via a hidden link; split layout selects into
    /// the detail pane with a square signal frame on the chosen card.
    @ViewBuilder
    private func chapterCard(for chapter: Chapter, recipesByUUID: [UUID: Recipe]) -> some View {
        if isSplit {
            Button { splitSelection = chapter.persistentModelID } label: {
                ChapterRow(chapter: chapter, recipesByUUID: recipesByUUID)
            }
            .buttonStyle(.plain)
            .overlay {
                // Square like the archive card it sits on (DSRadius.archive), drawn over its rule.
                if splitSelection == chapter.persistentModelID {
                    RoundedRectangle(cornerRadius: DSRadius.archive)
                        .strokeBorder(DSColor.signal, lineWidth: 2)
                }
            }
        } else {
            ChapterRow(chapter: chapter, recipesByUUID: recipesByUUID)
                .overlay {
                    NavigationLink(value: chapter) { EmptyView() }.opacity(0)
                }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Rolls Yet", systemImage: "film")
        } description: {
            Text("A Roll holds a recipe for each of the camera's custom slots C1–C\(Chapter.maxSlots) and loads them all at once. Slots can stay empty.")
        } actions: {
            Button("New Roll") { askForName() }
                .buttonStyle(.borderedProminent)
                .disabled(recipes.isEmpty)
            if recipes.isEmpty {
                Text("Create some recipes in the Library first.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private var starterRollCopyCount: Int { chapters.count { $0.uuid == StarterLibrary.rollUUID } }

    /// Silent on failure, like the Library's: the duplicate stays on screen for the user to delete.
    private func collapseStarterCopies() {
        do {
            try StarterLibrary.collapseCopies(in: modelContext)
        } catch {
            AppLog.error(.data, "Collapsing starter copies failed — \(AppLog.bounded(error))")
        }
    }

    private static let defaultName = "New Roll"

    private func askForName() {
        newRollName = ""
        showingNewRoll = true
    }

    /// Creates the roll with empty places and opens it.
    private func createChapter() {
        let name = newRollName.trimmingCharacters(in: .whitespaces)
        let chapter = Chapter(name: name.isEmpty ? Self.defaultName : name)
        modelContext.insert(chapter)
        // Saved before it is opened: the first save replaces the temporary persistentModelID the
        // selection and the path go by.
        do {
            try modelContext.save()
        } catch {
            AppLog.error(.data, "Saving a new roll failed — \(AppLog.bounded(error))")
        }
        if isSplit { splitSelection = chapter.persistentModelID } else { path.append(chapter) }
    }
}

/// A chapter's archive card: its name and count, the seven places with an LED each, and the names of
/// the recipes in them.
private struct ChapterRow: View {
    let chapter: Chapter
    let recipesByUUID: [UUID: Recipe]

    var body: some View {
        let slots = chapter.slots
        let count = RollSummary.count(slots)
        let names = RollSummary.names(slots) { recipesByUUID[$0]?.name }
        DSArchiveCard {
            HStack(alignment: .firstTextBaseline, spacing: DSSpacing.m) {
                Text(chapter.name)
                    .font(DSFont.headline)
                    .foregroundStyle(DSColor.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Text(count).dsMetaMono(DSColor.signalText)
            }
            .padding(DSSpacing.m)
            DSRule()
            HStack(spacing: 0) {
                ForEach(ChapterSlots.range, id: \.self) { slot in
                    if slot > ChapterSlots.range.lowerBound {
                        Rectangle().fill(DSColor.separator).frame(width: DSLine.hairline)
                    }
                    place(slot, isFilled: slots[slot] != nil)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            DSRule()
            Text(names)
                .font(DSFont.subhead)
                .foregroundStyle(DSColor.textSecondary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(DSSpacing.m)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(chapter.name), \(slots.filled.count) of \(Chapter.maxSlots) slots filled. \(names)")
    }

    private func place(_ slot: Int, isFilled: Bool) -> some View {
        VStack(spacing: DSSpacing.xs) {
            DSLED(isOn: isFilled, size: 6)
            Text("C\(slot)")
                .dsSmallMono(size: 11, weight: .bold)
                .foregroundStyle(isFilled ? DSColor.textPrimary : DSColor.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DSSpacing.s)
    }
}
