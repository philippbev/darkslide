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
/// does carry the camera's *state*, in one line, because speaking only with good news is worse
/// than silence: "Camera ready" when a camera is attached and nothing when one isn't makes the
/// first news of a missing camera an orange warning triangle on the next screen.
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
    /// Nil is not zero: until the first count the row shows no badge and the subtitle for a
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
                VStack(alignment: .leading, spacing: 18) {
                    zone("Develop") { developCard }
                    zone("No Camera Needed") { toolTiles }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .background(DSColor.background.ignoresSafeArea())
            .navigationTitle("Darkroom")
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

    private func zone<Content: View>(_ title: String,
                                     @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            DSSectionLabel(title).padding(.horizontal, 4)
            content()
        }
    }

    // MARK: Develop

    /// Develop, with its variant and its output nested inside the same card. Recent Results is
    /// where this pathway's work lands, not a fourth thing to do, and as a peer of Develop it would
    /// read like one.
    private var developCard: some View {
        VStack(spacing: 0) {
            NavigationLink(value: Destination.develop) {
                PathwayRow(icon: "wand.and.stars",
                           tint: DSColor.textPrimary,
                           tintSoft: DSColor.panel,
                           title: "Develop",
                           subtitle: "RAW files, developed on the camera itself.",
                           status: developStatus)
            }
            .buttonStyle(.plain)

            nestedDivider

            NavigationLink(value: Destination.testKitchen) {
                PathwayRow(icon: "square.grid.2x2",
                           tint: DSColor.textPrimary,
                           tintSoft: DSColor.panel,
                           title: "Test Strips",
                           subtitle: "Compare up to 3 recipes, side by side.",
                           nested: true)
            }
            .buttonStyle(.plain)

            nestedDivider

            NavigationLink(value: Destination.recentResults) {
                // Shown even with nothing developed, so the one place developed photos are kept can
                // be found before the first develop.
                PathwayRow(icon: "photo.stack",
                           tint: DSColor.textPrimary,
                           tintSoft: DSColor.panel,
                           title: "Recent Results",
                           subtitle: cookedCount == 0 ? "Photos you develop land here."
                                                     : "Photos you've developed, newest first.",
                           count: cookedCount,
                           nested: true)
            }
            .buttonStyle(.plain)
        }
        .themedCard()
    }

    /// Indented past the parent row's icon tile, so the nesting is visible in the rule as well as in
    /// the text.
    private var nestedDivider: some View {
        Divider().overlay(DSColor.separator).padding(.leading, 50)
    }

    /// The camera, in one line, in every state — including the states that block a develop.
    private var developStatus: PathwayStatus {
        switch camera.session.status {
        case .connecting:
            return PathwayStatus(symbol: .icon("antenna.radiowaves.left.and.right"),
                                 tint: DSColor.textSecondary, text: "Connecting…")
        case .working:
            return PathwayStatus(symbol: .icon("wand.and.stars"),
                                 tint: DSColor.signalText, text: "Developing…")
        case .connected, .failed, .disconnected:
            // A failed connection attempt leaves nothing connected, so it reads as "no camera"
            // rather than as an error the hub can do anything about — the reason and the retry both
            // live on the Develop screen and the Camera tab.
            guard camera.session.isConnected else {
                return PathwayStatus(symbol: .icon("cable.connector"),
                                     tint: DSColor.textSecondary, text: "No camera connected")
            }
            let name = camera.session.connected?.model?.displayName
                ?? camera.session.connected?.productName ?? "Camera"
            guard camera.session.canConvert else {
                return PathwayStatus(symbol: .icon("lock.fill"),
                                     tint: DSColor.textSecondary,
                                     text: "RAW conversion isn't available for \(name)")
            }
            return PathwayStatus(symbol: .dot, tint: DSColor.signalText, text: "\(name) · Ready")
        }
    }

    // MARK: No camera needed

    private var toolTiles: some View {
        HStack(spacing: 10) {
            NavigationLink(value: Destination.readRecipe) {
                ToolTile(icon: "doc.text.magnifyingglass",
                         title: "Read Recipe",
                         subtitle: "The settings inside a JPEG")
            }
            .buttonStyle(.plain)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// A pathway's current state, as one line under its subtitle.
///
/// Not a `note: String?` under one green checkmark — that can say "Camera ready" and nothing at all
/// about a camera that is missing.
private struct PathwayStatus {
    enum Symbol {
        case dot
        case icon(String)
    }

    let symbol: Symbol
    let tint: Color
    let text: String
}

/// One row in the Kitchen hub: icon tile, name, one line of what it's for, and an optional status
/// line or trailing count. `nested` renders the compact, indented variant used for a sub-pathway.
private struct PathwayRow: View {
    let icon: String
    let tint: Color
    let tintSoft: Color
    let title: String
    let subtitle: String
    var status: PathwayStatus?
    /// Trailing count, before the chevron. Omitted at zero — "0" is noise where absence says it.
    var count: Int?
    var nested = false

    private var tileSize: CGFloat { nested ? 32 : 44 }

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: nested ? 9 : 12, style: .continuous)
                .fill(tintSoft)
                .frame(width: tileSize, height: tileSize)
                .overlay {
                    Image(systemName: icon)
                        .font(.system(size: nested ? 14 : 19, weight: .medium))
                        .foregroundStyle(tint)
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(nested ? .subheadline.weight(.semibold) : DSFont.headline)
                    .foregroundStyle(DSColor.textPrimary)
                Text(subtitle)
                    .font(nested ? .caption : .subheadline)
                    .foregroundStyle(DSColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let status { statusLine(status) }
            }

            Spacer(minLength: 4)

            if let count, count > 0 {
                Text("\(count)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(DSColor.textSecondary)
            }

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(DSColor.textSecondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, nested ? 12 : 16)
        // Indent past the parent's icon tile so a sub-pathway's text starts clear of its parent's.
        .padding(.leading, nested ? 34 : 0)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func statusLine(_ status: PathwayStatus) -> some View {
        HStack(spacing: 5) {
            switch status.symbol {
            case .dot:
                Circle()
                    .fill(status.tint)
                    .frame(width: 7, height: 7)
            case .icon(let name):
                Image(systemName: name)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(status.tint)
            }
            Text(status.text)
                .font(.caption.weight(.medium))
                .foregroundStyle(status.tint)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 1)
    }
}

/// A no-camera tool. A tile rather than a text row, so it reads as its own zone.
private struct ToolTile: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(DSColor.panel)
                .frame(width: 36, height: 36)
                .overlay {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(DSColor.textPrimary)
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DSFont.headline)
                    .foregroundStyle(DSColor.textPrimary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(DSColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        // Both tiles fill the row's height so a two-line subtitle beside a one-line one doesn't
        // leave a short card next to a tall one.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(14)
        .themedCard(cornerRadius: 16)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
