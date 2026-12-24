import SwiftUI
import SwiftData

/// The **Darkroom** hub (`KitchenView` keeps its old type name): a launcher that states its own
/// structure.
///
/// Develop is the main pathway; Test Strips is a variant of it and Recent Results is its output;
/// Read Recipe has nothing to do with RAW or the camera at all.
///
/// So: two zones. **Develop** holds the pathway with its variant and its results nested beneath it,
/// and **No camera needed** holds the on-device tool, said once as a promise about the zone
/// instead of as a caveat on the card.
///
/// The hub carries no camera *controls* — connecting, the not-connected banner and connection help
/// live in `DevelopView` and `TestKitchenView`, which are the only pathways that need a camera. It
/// does carry the camera's *state*, in the CAMERA field (`DarkroomCameraField`).
struct KitchenView: View {
    @Environment(CameraServices.self) private var camera

    @Environment(\.modelContext) private var modelContext

    /// How many photos have been developed, for the Recent Results count; nil until first counted.
    ///
    /// A `fetchCount` refreshed in `onAppear`, not a `@Query`: the query materialises every row, so
    /// its cost grows with each develop while the count's stays flat. iPhone 16 Pro, 2026-08-27,
    /// Release, median of 7, fresh context per rep:
    ///
    ///                     25 rows    250 rows
    ///     `@Query`         0.765ms    7.403ms
    ///     `fetchCount`     0.042ms    0.039ms
    ///
    /// `onAppear` fires on all three routes back to this hub — entering the tab, popping a pushed
    /// destination, and leaving the tab and returning — so a develop that finishes behind a push
    /// shows on the way back. A CloudKit sync that lands a photo while the hub is on screen shows at
    /// the next appearance.
    ///
    /// Nil is not zero: until the first count the field shows a dash and the row the subtitle for a
    /// non-empty history, so a full library never flashes the "nothing developed yet" copy.
    @State private var cookedCount: Int?

    /// Every push out of this hub, as values. A typed path, not `isPresented` flags: an
    /// `isPresented` destination and a destination-form `NavigationLink` share one presentation slot
    /// per stack, so leaving and re-entering the tab can re-resolve that slot to the wrong screen.
    @State private var path: [Destination] = []

    private enum Destination: Hashable {
        case develop, testKitchen, recentResults, readRecipe
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: DSSpacing.block) {
                    Text("Darkroom")
                        .dsLargeTitle()
                        .accessibilityAddTraits(.isHeader)
                    DSDataFieldRow(fields: DarkroomHeader.fields(camera: cameraField, resultCount: cookedCount))
                    if let note = cameraField.note {
                        Text(note)
                            .font(DSFont.subhead)
                            .foregroundStyle(DSColor.textSecondary)
                    }
                    // Side by side where two fit: an iPad, an open iPhone Duo, a phone on its side.
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: DSSpacing.block, alignment: .top)],
                              alignment: .leading, spacing: DSSpacing.block) {
                        zone("Develop") { developRows }
                        zone("No Camera Needed") { toolRows }
                    }
                }
                .padding(DSSpacing.screenMargin)
            }
            .background(DSColor.background.ignoresSafeArea())
            // The title is drawn in the scroll view; the navigation title stays for the back button,
            // and an empty principal item keeps the bar from repeating it.
            .navigationTitle("Darkroom")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Color.clear.frame(width: 1, height: 1).accessibilityHidden(true)
                }
            }
            .settingsToolbarItem()
            .navigationDestination(for: Destination.self) { destination in
                switch destination {
                case .develop: DevelopView()
                case .testKitchen: TestKitchenView()
                case .recentResults: SavedComparisonsView()
                case .readRecipe: ReadRecipeView()
                }
            }
            .onAppear {
                cookedCount = try? modelContext.fetchCount(FetchDescriptor<CookedPhoto>())
            }
        }
    }

    private var cameraField: DarkroomCameraField {
        DarkroomCameraField(status: camera.session.status,
                            isConnected: camera.session.isConnected,
                            canConvert: camera.session.canConvert,
                            cameraName: camera.session.connected.map { $0.model?.displayName ?? $0.productName })
    }

    private func zone<Content: View>(_ title: String,
                                     @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: DSSpacing.s) {
            DSSectionLabel(title)
            VStack(spacing: 0) { content() }
                .dsArchiveFrame()
        }
    }

    /// Develop with its variant and its output in one frame. Recent Results is where this pathway's
    /// work lands, and it is shown even with nothing developed, so the one place developed photos
    /// are kept can be found before the first develop.
    @ViewBuilder
    private var developRows: some View {
        row(.develop, icon: "wand.and.stars", title: "Develop",
            subtitle: "RAW files, developed on the camera itself.")
        DSRule()
        row(.testKitchen, icon: "square.grid.2x2", title: "Test Strips",
            subtitle: "Compare up to \(TestKitchenView.maxRecipes) recipes, side by side.")
        DSRule()
        row(.recentResults, icon: "photo.stack", title: "Recent Results",
            subtitle: cookedCount == 0 ? "Photos you develop land here."
                                       : "Photos you've developed, newest first.")
    }

    private var toolRows: some View {
        row(.readRecipe, icon: "doc.text.magnifyingglass", title: "Read Recipe",
            subtitle: "The settings inside a JPEG.")
    }

    private func row(_ destination: Destination, icon: String, title: String, subtitle: String) -> some View {
        NavigationLink(value: destination) {
            DarkroomRow(icon: icon, title: title, subtitle: subtitle)
        }
        .buttonStyle(DSPlainPressStyle())
    }
}

/// One way into the Darkroom's work, built like a recipe row: a symbol column, a rule, the name and
/// one line of what it's for.
private struct DarkroomRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 0) {
            Image(systemName: icon)
                .font(DSFont.headline)
                .foregroundStyle(DSColor.textPrimary)
                .frame(width: DSSize.simulationColumn)
                .frame(maxHeight: .infinity)
                .background(DSColor.panel)
            DSRule(vertical: true)
            VStack(alignment: .leading, spacing: DSSpacing.xs) {
                Text(title)
                    .font(DSFont.headline)
                    .foregroundStyle(DSColor.textPrimary)
                Text(subtitle)
                    .font(DSFont.subhead)
                    .foregroundStyle(DSColor.textSecondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DSSpacing.m)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(DSColor.textSecondary)
                .padding(.trailing, DSSpacing.m)
        }
        .fixedSize(horizontal: false, vertical: true)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
