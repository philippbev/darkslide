import SwiftUI
import SwiftData

/// Browse, create, and delete Chapters — a recipe or nothing for each of the camera's custom slots,
/// pushed in one go. Fully usable offline; pushing happens from a chapter's detail.
struct ChaptersListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Query(sort: \Chapter.updatedAt, order: .reverse) private var chapters: [Chapter]
    @Query(Recipe.listFetch()) private var recipes: [Recipe]

    @State private var showingNewRoll = false
    @State private var newRollName = ""
    @State private var selection: PersistentIdentifier?
    @State private var compactColumn: NavigationSplitViewColumn = .sidebar
    @State private var detailState = RollDetailState()

    /// Whether the list and the detail are side by side, so the list marks the open roll.
    private var isSplit: Bool { horizontalSizeClass == .regular }

    /// Fast lookup from a recipe's stable uuid to the recipe, for slot summaries.
    private var recipesByUUID: [UUID: Recipe] {
        Dictionary(recipes.map { ($0.uuid, $0) }, uniquingKeysWith: { a, _ in a })
    }

    var body: some View {
        ListDetailSplit(compactColumn: $compactColumn, hasSelection: selectedChapter != nil) {
            chaptersColumn
        } detail: {
            detailColumn
        }
        .rollDetailPresentations(for: selectedChapter, state: $detailState)
    }

    private var selectedChapter: Chapter? {
        selection.flatMap { id in chapters.first { $0.persistentModelID == id } }
    }

    private func open(_ chapter: Chapter) {
        // Per roll, so the place chosen in one roll isn't the one shown in the next.
        if selection != chapter.persistentModelID { detailState = RollDetailState() }
        selection = chapter.persistentModelID
        compactColumn = .detail
    }

    @ViewBuilder
    private var detailColumn: some View {
        if let chapter = selectedChapter {
            // No `.id` per roll: with one, the bar loses its Back button when an iPhone Duo folds
            // (simulator, iOS 27.3, 2026-12-24). `open` resets what belongs to a single roll.
            NavigationStack { ChapterDetailView(chapter: chapter, state: $detailState) }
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
                    .dsProminent()
            }
        }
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
                        Button(role: .destructive) { modelContext.deleteNow([chapter]) } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        // The split view's signal tint would otherwise win over the role's red.
                        .tint(.red)
                    }
            }
        }
        .listStyle(.plain)
        .paperBackground()
    }

    /// One chapter card row. Side by side with the detail, the open roll's card has a square signal
    /// frame.
    private func chapterCard(for chapter: Chapter, recipesByUUID: [UUID: Recipe]) -> some View {
        let isChosen = isSplit && selection == chapter.persistentModelID
        return Button { open(chapter) } label: {
            ChapterRow(name: chapter.name, slots: chapter.slots,
                       recipeNames: RollSummary.names(chapter.slots) { recipesByUUID[$0]?.name })
        }
        .buttonStyle(.plain)
        .overlay {
            // Square like the archive card it sits on (DSRadius.archive), drawn over its rule.
            if isChosen {
                RoundedRectangle(cornerRadius: DSRadius.archive)
                    .strokeBorder(DSColor.signal, lineWidth: 2)
            }
        }
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Rolls Yet", systemImage: "film")
        } description: {
            Text("A Roll holds a recipe for each of the camera's custom slots C1–C\(Chapter.maxSlots) and loads them all at once. Slots can stay empty.")
        } actions: {
            Button("New Roll") { askForName() }
                .dsProminent()
                .disabled(recipes.isEmpty)
            if recipes.isEmpty {
                Text("Create some recipes in the Library first.")
                    .font(.footnote).foregroundStyle(DSColor.textSecondary)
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
        // selection goes by.
        do {
            try modelContext.save()
        } catch {
            AppLog.error(.data, "Saving a new roll failed — \(AppLog.bounded(error))")
        }
        open(chapter)
    }
}

/// A chapter's archive card: its name and count, the seven places with an LED each, and the names of
/// the recipes in them. Plain values rather than the roll: the list can run a row's body once more
/// after its roll was deleted, and reading the deleted roll there stops the app.
private struct ChapterRow: View {
    let name: String
    let slots: ChapterSlots
    let recipeNames: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        DSArchiveCard {
            let stacks = typeSize.isAccessibilitySize
            let layout = stacks ? AnyLayout(VStackLayout(alignment: .leading, spacing: DSSpacing.xs))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: DSSpacing.m))
            layout {
                Text(name)
                    .font(DSFont.headline)
                    .foregroundStyle(DSColor.textPrimary)
                    .lineLimit(DSTextSize.lines(typeSize))
                if !stacks { Spacer(minLength: 0) }
                Text(RollSummary.count(slots)).dsMetaMono(DSColor.textPrimary)
            }
            .padding(DSSpacing.m)
            .frame(maxWidth: .infinity, alignment: .leading)
            DSRule()
            HStack(spacing: 0) {
                ForEach(ChapterSlots.range, id: \.self) { slot in
                    if slot > ChapterSlots.range.lowerBound {
                        Rectangle().fill(DSColor.separator).frame(width: DSLine.hairline)
                    }
                    place(slot, isFilled: slots[slot] != nil)
                }
            }
            // Seven places share the row, so their labels stop growing before they touch.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .fixedSize(horizontal: false, vertical: true)
            DSRule()
            Text(recipeNames)
                .font(DSFont.subhead)
                .foregroundStyle(DSColor.textSecondary)
                .lineLimit(typeSize.isAccessibilitySize ? 6 : 2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(DSSpacing.m)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(slots.filled.count) of \(Chapter.maxSlots) slots filled. \(recipeNames)")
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
