import SwiftUI
import SwiftData

/// A Chapter's seven places as keys, like the Camera tab's, with the chosen place's archive card
/// below and a floating bar that loads the roll onto the camera. Places are edited right here: each
/// change touches only the place it names, or the two it swaps.
///
/// Loading reuses the standard safe-write flow (`PushView`) with the chapter's places pre-filled.
struct ChapterDetailView: View {
    @Bindable var chapter: Chapter

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(CameraServices.self) private var camera
    @Environment(AppRouter.self) private var router
    @Query(Recipe.listFetch(sortBy: [SortDescriptor(\Recipe.name)])) private var allRecipes: [Recipe]

    /// The place the card shows; nil until the user picks one (`RollSummary.selection`).
    @State private var chosenSlot: Int?
    /// The place the open recipe picker fills.
    @State private var pickerTarget: Identified<Int>?
    @State private var showingRename = false
    @State private var newName = ""
    @State private var showingPush = false
    @State private var showingDeleteConfirm = false
    @State private var showingShareOptions = false
    @State private var shareItem: ShareItem?
    @State private var exportError: String?
    @State private var exportRunner = RecipeExportRunner()

    @AppStorage(RememberedCamera.displayNameKey) private var rememberedName = ""
    @AppStorage(RememberedCamera.slotCountKey) private var rememberedSlotCount = 0

    private func recipe(for id: UUID) -> Recipe? { allRecipes.first { $0.uuid == id } }

    private var selectedSlot: Int { RollSummary.selection(chosenSlot, in: chapter.slots) }

    private var canPush: Bool { camera.slotWriter.canPush }

    /// The recipes a push writes and a shared file carries: the places that still have a recipe.
    private var loadableRecipes: [Recipe] { chapter.slots.recipeUUIDs.compactMap(recipe(for:)) }

    /// Recipes not already in this roll, offered by the picker.
    private var availableRecipes: [Recipe] {
        let used = Set(chapter.recipeUUIDs)
        return allRecipes.filter { !used.contains($0.uuid) }
    }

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
        ScrollView {
            VStack(alignment: .leading, spacing: DSSpacing.block) {
                header
                slotKeys
                if let fitNote {
                    Text(fitNote)
                        .font(DSFont.subhead)
                        .foregroundStyle(DSColor.textSecondary)
                }
                slotCard(selectedSlot)
            }
            .padding(DSSpacing.screenMargin)
        }
        .background(DSColor.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) { actionBar }
        .tint(DSColor.signal)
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
                        newName = chapter.name
                        showingRename = true
                    } label: { Label("Rename…", systemImage: "pencil") }
                    Divider()
                    Button(role: .destructive) { showingDeleteConfirm = true } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle").accessibilityLabel("More")
                }
            }
        }
        .sheet(item: $pickerTarget) { target in
            RecipePickerSheet(title: "Recipe for C\(target.value)",
                              choices: availableRecipes.map(RecipeChoice.init),
                              mode: .single,
                              emptyMessage: allRecipes.isEmpty ? "Your library has no recipes yet."
                                                               : "Every recipe is already in this roll.") { picked in
                guard case .library(let uuid)? = picked.first else { return }
                edit { $0[target.value] = uuid }
            }
        }
        .sheet(isPresented: $showingPush) {
            NavigationStack {
                PushView(preselectedRecipe: nil, preassignedSlots: chapter.slotAssignments)
            }
        }
        .sheet(item: $shareItem) { ShareSheet(items: $0.urls) }
        .alert("Rename Roll", isPresented: $showingRename) {
            TextField("Roll Name", text: $newName)
            Button("Cancel", role: .cancel) {}
            Button("Rename") { rename() }
        }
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
                modelContext.delete(chapter)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the roll only. The recipes in it stay in your library.")
        }
    }

    // MARK: Places

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: DSSpacing.m) {
            Text(chapter.name)
                .dsLargeTitle()
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Text("Slots \(RollSummary.count(chapter.slots))").dsMetaMono(DSColor.signalText)
        }
    }

    /// C1–C7. A tap shows the place's card; on an empty place it also asks for a recipe.
    private var slotKeys: some View {
        let slots = chapter.slots
        return DSSlotGrid {
            ForEach(ChapterSlots.range, id: \.self) { slot in
                DSSlotKey(slot: "C\(slot)",
                          name: slots[slot].map { recipe(for: $0)?.name ?? RollSummary.missingRecipe },
                          isOccupied: slots[slot] != nil,
                          isSelected: slot == selectedSlot) {
                    chosenSlot = slot
                    if slots[slot] == nil { pickerTarget = Identified(value: slot) }
                }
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
            Button(isFilled ? "Replace…" : "Choose Recipe…") { pickerTarget = Identified(value: slot) }
                .buttonStyle(.dsTextKey())
                .frame(minHeight: DSSize.touchTarget)
            if isFilled {
                Menu {
                    ForEach(ChapterSlots.range.filter { $0 != slot }, id: \.self) { other in
                        Button(swapLabel(other)) {
                            edit { $0.swap(slot, other) }
                            // The card follows the recipe to its new place.
                            chosenSlot = other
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
                    edit { $0[slot] = nil }
                    chosenSlot = slot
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

    private func edit(_ change: (inout ChapterSlots) -> Void) {
        var slots = chapter.slots
        change(&slots)
        guard slots != chapter.slots else { return }
        chapter.slots = slots
        chapter.touch()
    }

    private func rename() {
        let name = newName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty, name != chapter.name else { return }
        chapter.name = name
        chapter.touch()
    }

    // MARK: Actions

    private var actionBar: some View {
        DSFloatingActionBar(status: pushStatus) {
            HStack(spacing: DSSpacing.m) {
                DSIconKey(systemImage: "square.and.arrow.up", label: "Share") { initiateShare() }
                    .disabled(loadableRecipes.isEmpty)
                Button { showingPush = true } label: {
                    Label("Load Roll onto Camera", systemImage: "arrow.up.to.line")
                        .minimumScaleFactor(0.8)
                }
                .buttonStyle(.dsPrimary)
                .disabled(!canPush || loadableRecipes.isEmpty)
            }
            pushHint
        }
    }

    /// "X100VI   Write  Read back  Verify": what a push does, and to which camera.
    private var pushStatus: String {
        guard camera.session.isConnected else { return "No camera connected" }
        let name = camera.session.model?.displayName ?? "Camera"
        return canPush ? "\(name)   Write  Read back  Verify" : "\(name)   Read only"
    }

    /// Why the key is dim, and — when it's just a missing connection — the way to fix it.
    @ViewBuilder
    private var pushHint: some View {
        if loadableRecipes.isEmpty {
            // Nothing to push regardless of the camera, so the connection prompt would be noise.
            hintText("Tap a slot to put a recipe in this roll.")
        } else if !camera.session.isConnected {
            Button { router.selectedTab = .camera } label: {
                Text("Connect in the Camera tab")
                    .font(DSFont.subhead.weight(.semibold))
                    .foregroundStyle(DSColor.signalText)
                    .frame(maxWidth: .infinity, minHeight: DSSize.touchTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(DSPlainPressStyle())
        } else if !canPush {
            hintText(camera.slotWriter.pushBlockReason ?? "Push isn't available for \(camera.session.model?.displayName ?? "this camera").")
        }
    }

    private func hintText(_ text: String) -> some View {
        Text(text)
            .font(DSFont.subhead)
            .foregroundStyle(DSColor.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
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
