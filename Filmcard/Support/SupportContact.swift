import Foundation

/// How to reach whoever publishes the app.
enum SupportContact {
    /// The address every shared report and feedback message is sent to. Nothing offers to send there
    /// while `FeatureFlags.reportsEnabled` is false.
    static let address = "hello@bevier.cloud"

    /// Settings ▸ About ▸ Support, in every build: App Review Guideline 1.5 asks for a way to reach the
    /// developer in the app as well as on the Support URL. App Store Connect names the same page.
    static let pageURL = URL(string: "https://bevier.cloud/filmcard/")!
}
