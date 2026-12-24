/// The ways into the app that need no camera, listed on the Camera tab while none is connected.
///
/// The Demo Camera and the Demo Card are for everyone: someone deciding whether the app is for
/// them, and App Review, who has no Fujifilm body to plug in.
enum DemoEntry: String, CaseIterable, Identifiable {
    case camera
    case card
    /// The demo model converts, so the develop step's profile harvest never shows on it. This one
    /// presents as a GFX100 (read, write, no Darkroom), which is the only way to walk that step
    /// without owning such a body. Useful for checking the app, not for trying it out.
    case gfx100

    var id: String { rawValue }

    static func offered(diagnostics: Bool) -> [DemoEntry] {
        diagnostics ? allCases : [.camera, .card]
    }

    var title: String {
        switch self {
        case .camera: return "Connect Demo Camera"
        case .card: return "Light Table (Demo Card)"
        case .gfx100: return "Connect Demo as GFX100 (no Darkroom)"
        }
    }

    var subtitle: String? {
        switch self {
        case .camera: return "Read slots and load recipes on a simulated camera"
        case .card: return "Import sample pictures from a simulated memory card"
        case .gfx100: return nil
        }
    }
}
