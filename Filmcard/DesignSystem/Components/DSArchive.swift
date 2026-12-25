import SwiftUI

/// One field of a data sheet: a mono caption over a mono value.
struct DSDataField: Identifiable, Equatable {
    let label: String
    let value: String
    /// An LED before the value, lit or dark; nil for none.
    var led: Bool?
    /// A short mono note after the value, such as "As of 14.11.".
    var note: String?
    var id: String { label }
}

/// A field's caption and value, stacked.
struct DSDataFieldCell: View {
    let field: DSDataField
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(field.label).dsFieldLabel()
            HStack(alignment: .firstTextBaseline, spacing: DSSpacing.s) {
                if let led = field.led {
                    DSLED(isOn: led, size: 7, glows: led)
                        .alignmentGuide(.firstTextBaseline) { $0[.bottom] }
                }
                Text(field.value)
                    .font(DSFont.valueMono)
                    .foregroundStyle(DSColor.textPrimary)
                    .lineLimit(DSTextSize.lines(typeSize))
                    .minimumScaleFactor(0.8)
                if let note = field.note, !typeSize.isAccessibilitySize {
                    Text(note).dsFieldLabel().lineLimit(1)
                }
            }
            if let note = field.note, typeSize.isAccessibilitySize {
                Text(note).dsFieldLabel()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// A row of equally wide fields separated by 1.5 pt rules, framed: "ARCHIVE 024 | CAMERA 5/7".
struct DSDataFieldRow: View {
    let fields: [DSDataField]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let stacks = typeSize.isAccessibilitySize
        let layout = stacks ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            ForEach(Array(fields.enumerated()), id: \.element.id) { index, field in
                if index > 0 { DSRule(vertical: !stacks) }
                DSDataFieldCell(field: field)
                    .padding(.horizontal, DSSpacing.m)
                    .padding(.vertical, DSSpacing.s)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .dsArchiveFrame()
    }
}

/// The square archive card: `surface` inside a 1.5 pt rule. Its parts stack with rules between
/// them; see `DSArchiveHeader`, `DSSimulationBand`, `DSDataSheet` and `DSArchiveFooter`.
struct DSArchiveCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .dsArchiveFrame()
    }
}

/// The card's head: the object number on the left, side fields (SLOT, CHAPTER, CREATED) on the
/// right, a rule between them.
struct DSArchiveHeader: View {
    /// "034".
    let objectNumber: String
    let fields: [DSDataField]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let stacks = typeSize.isAccessibilitySize
        let layout = stacks ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            Text(objectNumber)
                .dsObjectNumber(size: 64)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, DSSpacing.m)
                .padding(.vertical, DSSpacing.s)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel("Archive number \(objectNumber)")
            DSRule(vertical: !stacks)
            VStack(spacing: 0) {
                ForEach(Array(fields.enumerated()), id: \.element.id) { index, field in
                    if index > 0 { DSSeparator() }
                    DSDataFieldCell(field: field)
                        .padding(.horizontal, DSSpacing.m)
                        .padding(.vertical, DSSpacing.xs + 2)
                }
            }
            .frame(width: stacks ? nil : 128)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// The title and description between the head and the simulation band.
struct DSArchiveTitle: View {
    let title: String
    var description: String?

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpacing.xs) {
            Text(title)
                .font(DSFont.title)
                .foregroundStyle(DSColor.textPrimary)
            if let description {
                Text(description)
                    .font(DSFont.subhead)
                    .foregroundStyle(DSColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DSSpacing.m)
    }
}

/// The film simulation as a 64 pt band of its color: its name in heavy type, the code on the right.
struct DSSimulationBand: View {
    let simulation: FilmSimulation?
    @ScaledMetric(relativeTo: .title2) private var nameSize: CGFloat = 22
    @Environment(\.dynamicTypeSize) private var typeSize

    private var fill: Color { simulation?.dsFill ?? DSNoSimulation.fill }
    private var text: Color { simulation?.dsText ?? DSNoSimulation.text }

    var body: some View {
        HStack {
            Text(simulation?.displayName ?? "No Film Simulation")
                .font(.system(size: nameSize, weight: .heavy))
                .lineLimit(DSTextSize.lines(typeSize))
                .minimumScaleFactor(0.7)
            Spacer(minLength: DSSpacing.s)
            Text(simulation?.dsCode ?? DSNoSimulation.code)
                .dsSmallMono(size: 13, weight: .bold)
        }
        .foregroundStyle(text)
        .padding(.horizontal, DSSpacing.m)
        .padding(.vertical, DSSpacing.s)
        .frame(maxWidth: .infinity, minHeight: DSSize.simulationBandHeight)
        .background(fill)
        .accessibilityElement(children: .combine)
    }
}

/// The settings in two columns of caption over value, with 1 pt lines inside.
struct DSDataSheet: View {
    let fields: [DSDataField]
    @Environment(\.dynamicTypeSize) private var typeSize

    private var columns: Int { DSTextSize.dataSheetColumns(typeSize) }

    private var rows: [[DSDataField]] {
        stride(from: 0, to: fields.count, by: columns)
            .map { Array(fields[$0..<min($0 + columns, fields.count)]) }
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                if index > 0 { DSSeparator() }
                HStack(spacing: 0) {
                    DSDataFieldCell(field: row[0])
                        .padding(.horizontal, DSSpacing.m)
                        .padding(.vertical, DSSpacing.s)
                    if columns > 1 {
                        Rectangle().fill(DSColor.separator).frame(width: DSLine.hairline)
                        Group {
                            if row.count > 1 { DSDataFieldCell(field: row[1]) } else { Color.clear }
                        }
                        .padding(.horizontal, DSSpacing.m)
                        .padding(.vertical, DSSpacing.s)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// The card's foot: the decorative barcode and a mono line such as "X100VI  AS WRITTEN".
struct DSArchiveFooter: View {
    let barcodeSeed: String
    let text: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let stacks = typeSize.isAccessibilitySize
        let layout = stacks ? AnyLayout(VStackLayout(alignment: .leading, spacing: DSSpacing.m))
            : AnyLayout(HStackLayout(spacing: DSSpacing.m))
        layout {
            DSBarcode(seed: barcodeSeed)
                .frame(maxWidth: 140)
            if !stacks { Spacer(minLength: 0) }
            Text(text).dsMetaMono(DSColor.textPrimary)
        }
        .padding(DSSpacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A square tag such as a chapter: STREET.
struct DSTag: View {
    let text: String
    var systemImage: String?

    var body: some View {
        HStack(spacing: DSSpacing.xs) {
            if let systemImage { Image(systemName: systemImage).font(DSFont.metaMono.weight(.bold)) }
            Text(text)
                .dsSmallMono(size: 11, weight: .bold)
                .textCase(.uppercase)
                .tracking(DSFont.metaMonoTracking * DSFont.metaMonoSize)
                .lineLimit(1)
        }
        .foregroundStyle(DSColor.textPrimary)
        .padding(.horizontal, DSSpacing.s)
        .padding(.vertical, DSSpacing.xs)
        .overlay(Rectangle().strokeBorder(DSColor.rule, lineWidth: DSLine.rule))
        .accessibilityElement(children: .combine)
    }
}

#Preview("Archive card") {
    ScrollView {
        VStack(alignment: .leading, spacing: DSSpacing.l) {
            DSDataFieldRow(fields: [DSDataField(label: "Archive", value: "024"),
                                    DSDataField(label: "Camera", value: "5/7")])
            DSArchiveCard {
                DSArchiveHeader(objectNumber: "034",
                                fields: [DSDataField(label: "Slot", value: "C3"),
                                         DSDataField(label: "Roll", value: "Street"),
                                         DSDataField(label: "Created", value: "2026-11-14")])
                DSRule()
                DSArchiveTitle(title: "Late Light", description: "Warm, soft contrast for late light.")
                DSSimulationBand(simulation: .classicNeg)
                DSDataSheet(fields: [DSDataField(label: "Dynamic Range", value: "DR400"),
                                     DSDataField(label: "Grain", value: "Weak Small"),
                                     DSDataField(label: "Highlight", value: DSValueFormat.signed(-1)),
                                     DSDataField(label: "Shadow", value: DSValueFormat.signed(2)),
                                     DSDataField(label: "White Balance", value: "R+2  B\u{2212}5")])
                DSRule()
                DSArchiveFooter(barcodeSeed: "lua-de-mel", text: "X100VI  As Written")
            }
            HStack { DSTag(text: "Street"); DSTag(text: "Travel", systemImage: "tag") }
        }
        .padding()
    }
    .background(DSColor.background)
}

/// Tags and keys that wrap onto further lines, left-aligned.
struct DSFlowLayout: Layout {
    var spacing: CGFloat = DSSpacing.s

    /// A tag's own size, or the row's width when the tag is wider than that: it then shortens
    /// inside the screen instead of running off it.
    private func size(of subview: LayoutSubview, in width: CGFloat) -> CGSize {
        let ideal = subview.sizeThatFits(.unspecified)
        return ideal.width > width ? subview.sizeThatFits(ProposedViewSize(width: width, height: nil)) : ideal
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for subview in subviews {
            let size = size(of: subview, in: width)
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += size.width + spacing
            widest = max(widest, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: width == .infinity ? widest : width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = size(of: subview, in: bounds.width)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// A section under an archive card: a mono heading over a framed body.
struct DSArchiveSection<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpacing.s) {
            Text(title).dsMetaMono(DSColor.textPrimary).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: DSSpacing.m) { content }
                .padding(DSSpacing.m)
                .frame(maxWidth: .infinity, alignment: .leading)
                .dsArchiveFrame()
        }
    }
}
