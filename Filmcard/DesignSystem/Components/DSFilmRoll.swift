import SwiftUI

/// One frame of the film strip: a place of the roll and the recipe in it.
struct DSFilmFrame: Identifiable, Equatable {
    /// What the frame shows of a recipe.
    struct Recipe: Equatable {
        let name: String
        let simulation: FilmSimulation?
        /// "034", or a dash for a recipe without a number.
        let objectNumber: String
    }

    enum Content: Equatable {
        case recipe(Recipe)
        /// The place names a recipe that can't be shown, with the text that says so.
        case missing(String)
        case empty
    }

    /// The place's number: 1 for C1.
    let slot: Int
    let content: Content

    var id: Int { slot }
    var slotLabel: String { "C\(slot)" }

    var title: String {
        switch content {
        case .recipe(let recipe): return recipe.name
        case .missing(let text): return text
        case .empty: return "Empty"
        }
    }

    /// The film simulation under the name.
    var detail: String? {
        guard case .recipe(let recipe) = content else { return nil }
        return recipe.simulation?.displayName
    }

    var objectNumber: String? {
        guard case .recipe(let recipe) = content else { return nil }
        return recipe.objectNumber
    }

    fileprivate var simulation: FilmSimulation? {
        guard case .recipe(let recipe) = content else { return nil }
        return recipe.simulation
    }

    var accessibilityLabel: String {
        ["Slot \(slotLabel)", title, detail].compactMap { $0 }.joined(separator: ", ")
    }

    /// Only a recipe's frame is in its simulation's color. The others stay plain, so an empty place
    /// can't be taken for a filled one.
    fileprivate var fill: Color { simulation?.dsFill ?? DSColor.surface }
    fileprivate var text: Color {
        if let simulation { return simulation.dsText }
        return content == .empty ? DSColor.textSecondary : DSColor.textPrimary
    }
}

/// A roll as a 35 mm film: the cartridge with the roll's name, and the strip pulled out of it with
/// one frame per place. The chosen frame's number is on signal blue.
struct DSFilmRoll: View {
    let title: String
    /// How full the roll is: "Slots 5/7".
    let note: String
    /// Decides the barcode's pattern.
    let seed: String
    let frames: [DSFilmFrame]
    let selectedSlot: Int
    let onSelect: (Int) -> Void

    /// Past this width the frames turn into long empty bars, as in the iPad's detail column.
    private static let maxWidth: CGFloat = 520

    var body: some View {
        VStack(spacing: 0) {
            DSFilmCartridge(title: title, note: note, seed: seed, frames: frames)
            DSFilmStrip(frames: frames, selectedSlot: selectedSlot, onSelect: onSelect)
                .padding(.horizontal, DSFilmCartridge.spoolWidth + DSSpacing.xs)
        }
        .frame(maxWidth: Self.maxWidth)
        .frame(maxWidth: .infinity)
    }
}

/// The cartridge: a label between the two ends of the spool, with a stripe in the frames' colors.
private struct DSFilmCartridge: View {
    let title: String
    let note: String
    let seed: String
    let frames: [DSFilmFrame]

    static let spoolWidth: CGFloat = 10
    private static let barcodeWidth: CGFloat = 72

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                ForEach(frames) { $0.fill }
            }
            .frame(height: DSSpacing.s)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DSSpacing.s) {
                Text(title)
                    .dsLargeTitle()
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                HStack(alignment: .bottom, spacing: DSSpacing.m) {
                    Text(note).dsMetaMono(DSColor.textPrimary)
                    Spacer(minLength: 0)
                    DSBarcode(seed: seed).frame(width: Self.barcodeWidth)
                }
            }
            .padding(DSSpacing.m)
        }
        .background(DSColor.surface)
        .padding(.vertical, DSLine.rule * 2)
        .padding(.horizontal, DSSpacing.m)
        .background(DSColor.film, in: RoundedRectangle(cornerRadius: DSSpacing.s, style: .continuous))
        .padding(.horizontal, Self.spoolWidth)
        .background {
            // The spool's ends stick out on both sides, shorter than the cartridge.
            RoundedRectangle(cornerRadius: DSSpacing.xs, style: .continuous)
                .fill(DSColor.film)
                .padding(.vertical, DSSpacing.xxl)
        }
    }
}

/// The strip: frames below each other on black film, with perforations down both edges.
private struct DSFilmStrip: View {
    let frames: [DSFilmFrame]
    let selectedSlot: Int
    let onSelect: (Int) -> Void

    private static let edgeWidth: CGFloat = 26
    private static let gap: CGFloat = 6

    var body: some View {
        VStack(spacing: Self.gap) {
            ForEach(frames) { frame in
                DSFilmFrameKey(frame: frame, isSelected: frame.slot == selectedSlot) { onSelect(frame.slot) }
            }
        }
        .padding(.vertical, Self.gap)
        .padding(.horizontal, Self.edgeWidth)
        .background {
            HStack(spacing: 0) {
                DSFilmPerforations().frame(width: Self.edgeWidth)
                Spacer(minLength: 0)
                DSFilmPerforations().frame(width: Self.edgeWidth)
            }
            .background(DSColor.film)
            .accessibilityHidden(true)
        }
    }
}

/// The holes along one edge of the film, which show the ground behind it.
private struct DSFilmPerforations: View {
    private static let hole = CGSize(width: 11, height: 14)
    private static let pitch: CGFloat = 23

    var body: some View {
        Canvas { context, size in
            var y = (Self.pitch - Self.hole.height) / 2
            while y + Self.hole.height <= size.height {
                let rect = CGRect(origin: CGPoint(x: (size.width - Self.hole.width) / 2, y: y), size: Self.hole)
                context.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(DSColor.background))
                y += Self.pitch
            }
        }
    }
}

struct DSFilmFrameKey: View {
    let frame: DSFilmFrame
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private static let minHeight: CGFloat = 56

    var body: some View {
        Button(action: action) {
            HStack(spacing: DSSpacing.m) {
                Text(frame.slotLabel)
                    // Digits of one width, so the names below each other start on one line.
                    .font(DSFont.title.monospacedDigit())
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, DSSpacing.s)
                    .frame(maxHeight: .infinity)
                    .foregroundStyle(isSelected ? DSColor.onSignal : frame.text)
                    .background(isSelected ? DSColor.signal : .clear)
                VStack(alignment: .leading, spacing: 2) {
                    Text(frame.title)
                        .font(DSFont.headline)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? 3 : 2)
                    if let detail = frame.detail {
                        // Cut off, "Classic Neg." and "Classic Chrome" read the same.
                        Text(detail).dsSmallMono(size: 11)
                            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                    }
                }
                .multilineTextAlignment(.leading)
                .padding(.vertical, DSSpacing.s)
                .frame(minHeight: Self.minHeight)
                Spacer(minLength: 0)
                // The name needs the width at the largest text sizes; the card below repeats the number.
                if let number = frame.objectNumber, !dynamicTypeSize.isAccessibilitySize {
                    Text(number).dsSmallMono(size: 11).padding(.trailing, DSSpacing.m)
                }
            }
            // Beside the slot number, any larger text breaks "Classic Chrome" inside its words.
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            // The number's blue field takes the row's height instead of stretching it.
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(frame.text)
            .background(frame.fill)
            // Acros and Monochrome are black in light mode, like the film they lie on.
            .overlay(Rectangle().strokeBorder(DSColor.filmFrameEdge, lineWidth: DSLine.hairline))
            .contentShape(Rectangle())
        }
        .buttonStyle(DSPlainPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(frame.accessibilityLabel)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

#Preview("Film roll") {
    let simulations: [FilmSimulation] = [.classicNeg, .realaAce, .classicChrome, .nostalgicNeg, .acrosR]
    ScrollView {
        DSFilmRoll(title: "Weekend Away", note: "Slots 6/7", seed: "weekend",
                   frames: simulations.enumerated().map { index, simulation in
                       DSFilmFrame(slot: index + 1,
                                   content: .recipe(.init(name: "Recipe \(index + 1)", simulation: simulation,
                                                          objectNumber: "00\(index + 1)")))
                   } + [DSFilmFrame(slot: 6, content: .missing("Missing recipe")),
                        DSFilmFrame(slot: 7, content: .empty)],
                   selectedSlot: 1) { _ in }
            .padding()
    }
    .background(DSColor.background)
}
