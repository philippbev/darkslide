import SwiftUI
import UIKit

/// The navigation bar in the design system's type, applied once at launch: large titles in the
/// heavy cut, inline titles semibold, both the system face and both following Dynamic Type.
/// Replaces the first design's serif titles.
enum DSAppearance {
    static func apply() {
        let large = UIFont.preferredFont(forTextStyle: .largeTitle)
        let inline = UIFont.preferredFont(forTextStyle: .headline)
        let largeTitle = UIFontMetrics(forTextStyle: .largeTitle)
            .scaledFont(for: .systemFont(ofSize: large.pointSize, weight: .heavy))
        let inlineTitle = UIFontMetrics(forTextStyle: .headline)
            .scaledFont(for: .systemFont(ofSize: inline.pointSize, weight: .semibold))

        // Blurred bar once content scrolls under it, transparent at rest so the background runs
        // behind the large title.
        let standard = UINavigationBarAppearance()
        standard.configureWithDefaultBackground()
        let scrollEdge = UINavigationBarAppearance()
        scrollEdge.configureWithTransparentBackground()
        for appearance in [standard, scrollEdge] {
            appearance.largeTitleTextAttributes = [.font: largeTitle, .foregroundColor: DSColor.Tokens.textPrimary.uiColor]
            appearance.titleTextAttributes = [.font: inlineTitle, .foregroundColor: DSColor.Tokens.textPrimary.uiColor]
        }
        UINavigationBar.appearance().standardAppearance = standard
        UINavigationBar.appearance().scrollEdgeAppearance = scrollEdge
    }
}

extension View {
    /// A navigation bar control in the text color: Close, Edit, the gear, a menu. The signal blue
    /// stays with the bar's one primary action, `dsProminent()`.
    func dsBarItem() -> some View { tint(DSColor.textPrimary) }

    /// The one primary action of a bar or an empty state, such as Save: white on the signal blue. The
    /// fill is named here because the tint the screens inherit is the lighter blue made for text.
    func dsProminent() -> some View { buttonStyle(.borderedProminent).tint(DSColor.signal) }

    /// A system switch that is on fills with the signal blue, for the same reason as `dsProminent()`.
    func dsSwitchTint() -> some View { tint(DSColor.signal) }

    /// The black surface a photo is judged on, the same in light and dark mode. Text, bars and
    /// materials on it use their dark variants, because light mode's near-black text can't be read
    /// over black. The bar's background is named too: the system ignores a bar's color scheme while
    /// its background is hidden.
    func dsPhotoStage() -> some View {
        background(Color.black.ignoresSafeArea())
            .environment(\.colorScheme, .dark)
            .toolbarBackground(Color.black, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

/// A section's mono caption over its content: "WHAT CHANGES".
struct DSSectionLabel: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .dsMetaMono(DSColor.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }
}
