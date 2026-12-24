import Foundation

/// Build-time switches for features that are written and working but deliberately not exposed yet.
///
/// Unlike ``DiagnosticMode`` — a user-facing toggle in Settings — these aren't discoverable at all:
/// flipping one is a code change. Use this when a feature should stay in the codebase (and keep
/// compiling, so it doesn't rot) while being invisible to everyone using the app.
enum FeatureFlags {
    /// **Reports and feedback** — every way a report, test result or feedback message leaves the
    /// app for `SupportContact.address`. Hidden.
    ///
    /// Filmcard doesn't collect reports yet: the address and the sending flow came from the
    /// original app, and a report should reach someone who has said they'll read it. What the flag
    /// hides is listed once, in `ReportSurfaces`, which every gated view reads instead of this flag:
    /// Send Feedback, the Share button and support address on the diagnostics screen, the "Report a
    /// Problem" prompts on the Camera and Darkroom screens, and the Camera Test, whose whole purpose
    /// is a report for the developer. The diagnostics report itself stays reachable from Settings,
    /// with Copy, because reading it on the device sends nothing.
    ///
    /// Flipping this back on is a privacy change: the privacy policy (`docs/privacy-policy.md`)
    /// says reports aren't collected, so it needs updating in the same change.
    static let reportsEnabled = false

    /// **iCloud sync** — the switch in Settings and the CloudKit store behind it. Off for version 1
    /// (Philipp, 2026-12-24): the container has no production schema yet, and sync has never been
    /// tested in Filmcard. Fields in a production schema can't be removed or renamed, so it waits
    /// until the model has settled.
    ///
    /// Flipping this on also needs `remote-notification` back in `UIBackgroundModes` (Info.plist),
    /// the iCloud entitlements in `scripts/archive-testflight.sh`, a deployed schema
    /// (`docs/cloudkit-schema.md`) and Section 8 of `docs/privacy-policy.md`.
    static let iCloudSyncEnabled = false

    /// **Location Track** — recording the way on the phone, and placing imported photos by it on the
    /// Light Table. Hidden: recording proved unreliable in use (Philipp, 2026-12-24).
    ///
    /// Positions come only from recorded tracks, so geotagging goes with it. Tracks an earlier build
    /// saved stay on the device, unread. While this is off nothing asks for the location permission.
    ///
    /// Flipping this on also needs `location` back in `UIBackgroundModes` (Info.plist): without it,
    /// `LocationRecorder` stops the app when it asks to go on in the background. The privacy policy
    /// (`docs/privacy-policy.md`) needs its section on tracks back (version 1.2 has it).
    static let locationTrackEnabled = false
}
