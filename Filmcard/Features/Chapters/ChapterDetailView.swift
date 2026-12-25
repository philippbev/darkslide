import SwiftUI
import SwiftData

/// A Chapter's seven places as the frames of a film, with the chosen place's archive card below and a floating bar that loads the roll onto the camera. Places are edited right here: each
/// change touches only the place it names, or the two it swaps.
///
/// Loading reuses the standard safe-write flow (`PushView`) with the chapter's places pre-filled.
struct ChapterDetailView: View {
    @Bindable var chapter: Chapter
    /// Presented by the Rolls screen (`rollDetailPresentations`), so a fold doesn't end it.
    @Binding var state: RollDetailState

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(CameraServices.self) private var camera
    @Query(Recipe.listFetch(sortBy: [SortDescriptor(\Recipe.name)])) private var allRecipes: [Recipe]

    @State private var showingDeleteConfirm = false
    @State private var showingShareOptions = false
    @State private var shareItem: ShareItem?
    @State private var exportError: String?
    @State private var exportRunner = RecipeExportRunner()

    @AppStorage(RememberedCamera.displayNameKey) private var rememberedName = ""
    @AppStorage(RememberedCamera.slotCountKey) private var rememberedSlotCount = 0

    /// Where a tap on a frame scrolls to.
    private static let cardID = "slotCard"

    private func recipe(for id: UUID) -> Recipe? { allRecipes.first { $0.uuid == id } }

    private var selectedSlot: Int { RollSummary.selection(state.chosenSlot, in: chapter.slots) }

    private var canPush: Bool { camera.slotWriter.canPush }

    /// The recipes a push writes and a shared file carries: the places that still have a recipe.
    private var loadableRecipes: [Recipe] { chapter.slots.recipeUUIDs.compactMap(recipe(for:)) }

    /// The camera this chapter's slots are measured against: the connected one when it can be pushed
    /// to, else the last one that could. Nil when there is no such camera, or while a connected body
    /// can't be pushed to — the action bar already says why, and another camera's slot count would
    /// only muddle it.
    private var slotFit: (camera: RememberedCamera, isConnected: Bool)? {
        if camera.session.isConnected {
            guard canPush, let model = camera.session.model,
                  let live = RememberedCamera(displayName: model.displayName, slotCount: camera.slotReader.effectiveSlotCount)
            else { return nil }
            return (live, true)
        }
        return RememberedCamera(displayName: rememberedName, slotCount: rememberedSlotCount).map { ($0, false) }
    }

    /// Says which of the roll's places `slotFit`'s camera doesn't have.
    private var fitNote: String? {
        slotFit.flatMap {
            RollSummary.fitNote(leftOut: chapter.slotsBeyond($0.camera.slotCount), cameraName: $0.camera.displayName,
                                slotCount: $0.camera.slotCount, isConnected: $0.isConnected)
        }
    }

    var body: some View {
        // Another device or the list can delete it while this screen is still up.
        if chapter.isGoneFromStore {
            DSColor.background.ignoresSafeArea()
        } else {
            screen
        }
    }

    private var screen: some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(alignment: .leading, spacing: DSSpacing.block) {
                    film(scroll)
                    if let fitNote {
                        Text(fitNote)
                            .font(DSFont.subhead)
                            .foregroundStyle(DSColor.textSecondary)
                    }
                    slotCard(selectedSlot).id(Self.cardID)
                }
                .padding(DSSpacing.screenMargin)
            }
        }
        .background(DSColor.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) { actionBar }
        .tint(DSColor.signalText)
        .navigationTitle(chapter.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // The name is drawn in the scroll view; an empty principal item keeps the bar from
            // repeating it.
            ToolbarItem(placement: .principal) {
                Color.clear.frame(width: 1, height: 1).accessibilityHidden(true)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        state.newName = chapter.name
                        state.showingRename = true
                    } label: { Label("Rename…", systemImage: "pencil") }
                    Divider()
                    Button(role: .destructive) { showingDeleteConfirm = true } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle").accessibilityLabel("More")
                }
                .dsBarItem()
            }
        }
        .sheet(item: $shareItem) { ShareSheet(items: $0.urls) }
        .confirmationDialog("Share Roll", isPresented: $showingShareOptions, titleVisibility: .visible) {
            Button("Include Sample Photos") { share(includePhotos: true) }
            Button("Recipes Only") { share(includePhotos: false) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The file holds this roll and its recipes. Opening it in Filmcard restores both.")
        }
        .alert("Export Failed", isPresented: Binding(isPresent: $exportError)) {
            Button("OK", role: .cancel) {}
        } message: { Text(exportError ?? "") }
        .exportProgress(exportRunner)
        .confirmationDialog("Delete “\(chapter.name)”?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete Roll", role: .destructive) {
                modelContext.deleteNow([chapter])
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the roll only. The recipes in it stay in your library.")
        }
    }

    // MARK: Places

    /// The roll as a film, C1–C7. A tap brings the place's card into view, since the strip can fill
    /// the screen; on an empty place it asks for a recipe instead.
    private func film(_ scroll: ScrollViewProxy) -> some View {
        let slots = chapter.slots
        return DSFilmRoll(title: chapter.name,
                          note: "Slots \(RollSummary.count(slots))",
                          seed: chapter.uuid.uuidString,
                          frames: RollSummary.frames(slots) { id in
                              recipe(for: id).map {
                                  DSFilmFrame.Recipe(name: $0.name, simulation: $0.settings.filmSimulation,
                                                     objectNumber: RecipeRow.objectNumber($0.archiveNumber))
                              }
                          },
                          selectedSlot: selectedSlot) { slot in
            state.chosenSlot = slot
            if slots[slot] == nil {
                state.pickerTarget = Identified(value: slot)
            } else {
                withAnimation(reduceMotion ? nil : .default) { scroll.scrollTo(Self.cardID, anchor: .top) }
            }
        }
    }

    /// The chosen place as an archive card: its label as the number, the recipe in it, and the keys
    /// that change it.
    private func slotCard(_ slot: Int) -> some View {
        let id = chapter.slots[slot]
        let held = id.flatMap(recipe(for:))
        return DSArchiveCard {
            DSArchiveHeader(objectNumber: "C\(slot)", fields: [
                DSDataField(label: "State", value: id == nil ? "Empty" : "Set", led: id != nil),
                DSDataField(label: "Archive", value: held.map { RecipeRow.objectNumber($0.archiveNumber) } ?? "—")
            ])
            DSRule()
            if let held {
                DSArchiveTitle(title: held.name, description: held.displayCredit.map { "Recipe by \($0)" })
                DSSimulationBand(simulation: held.settings.filmSimulation)
                DSDataSheet(fields: RecipeDetailArchive.dataSheetFields(for: held.settings))
                DSRule()
            } else if id != nil {
                DSArchiveTitle(title: RollSummary.missingRecipe,
                               description: "This recipe is no longer in your library. Loading the roll skips C\(slot).")
            } else {
                DSArchiveTitle(title: "Empty",
                               description: "Loading the roll leaves C\(slot) on the camera as it is.")
            }
            slotActions(slot, isFilled: id != nil)
                .padding(.horizontal, DSSpacing.m)
                .padding(.vertical, DSSpacing.s)
        }
    }

    private func slotActions(_ slot: Int, isFilled: Bool) -> some View {
        DSFlowLayout {
            Button(isFilled ? "Replace…" : "Choose Recipe…") { state.pickerTarget = Identified(value: slot) }
                .buttonStyle(.dsTextKey())
                .frame(minHeight: DSSize.touchTarget)
            if isFilled {
                Menu {
                    ForEach(ChapterSlots.range.filter { $0 != slot }, id: \.self) { other in
                        Button(swapLabel(other)) {
                            chapter.editSlots { $0.swap(slot, other) }
                            // The card follows the recipe to its new place.
                            state.chosenSlot = other
                        }
                    }
                } label: {
                    Text("Swap…")
                }
                .menuStyle(.button)
                .buttonStyle(.dsTextKey())
                .frame(minHeight: DSSize.touchTarget)
                .accessibilityLabel("Swap C\(slot) with another slot")
                // The role alone colors it: the recipe stays in the library, so it doesn't ask.
                Button("Remove", role: .destructive) {
                    chapter.editSlots { $0[slot] = nil }
                    state.chosenSlot = slot
                }
                .buttonStyle(.dsTextKey())
                .frame(minHeight: DSSize.touchTarget)
                .accessibilityLabel("Remove from C\(slot)")
            }
        }
    }

    /// "C5   Natura 1600", "C2   Empty".
    private func swapLabel(_ slot: Int) -> String {
        let name = chapter.slots[slot].map { recipe(for: $0)?.name ?? RollSummary.missingRecipe }
        return "C\(slot)   \(name ?? "Empty")"
    }

    // MARK: Actions

    private var actionBar: some View {
        LoadActionBar(title: "Load Roll onto Camera",
                      emptyNote: loadableRecipes.isEmpty ? "Tap a slot to add a recipe" : nil,
                      canShare: !loadableRecipes.isEmpty,
                      onShare: initiateShare,
                      onLoad: { state.showingLoad = true })
    }

    /// Ask whether to embed photos when a recipe in the chapter has any; otherwise export straight
    /// away.
    private func initiateShare() {
        if loadableRecipes.contains(where: { !$0.sortedPhotos.isEmpty }) { showingShareOptions = true }
        else { share(includePhotos: false) }
    }

    private func share(includePhotos: Bool) {
        guard let snapshot = RecipeExportSnapshot.chapter(chapter, recipes: allRecipes,
                                                          includePhotos: includePhotos) else { return }
        exportRunner.start(snapshot, named: chapter.name) { result in
            switch result {
            case .success(let url): shareItem = ShareItem(url: url)
            case .failure(let error): exportError = error.localizedDescription
            }
        }
    }
}
