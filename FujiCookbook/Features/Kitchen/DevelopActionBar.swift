import SwiftUI

/// The one step that comes next on Develop and Test Strips, for the bar's line and its key.
enum DevelopActionState: Equatable {
    case developing
    case needsFiles
    case needsRecipe
    /// A Camera Test run whose outcome still has to be saved.
    case resultPending
    case notConnected
    /// Connected to a body whose RAW conversion the app does not use.
    case unavailable(camera: String)
    case ready(camera: String)

    /// What the user picks comes before the camera: files and a recipe can be staged without one.
    init(isDeveloping: Bool, fileCount: Int, recipeCount: Int, isResultPending: Bool,
         isConnected: Bool, canConvert: Bool, cameraName: String?) {
        let camera = cameraName ?? "Camera"
        if isDeveloping {
            self = .developing
        } else if isResultPending {
            self = .resultPending
        } else if fileCount == 0 {
            self = .needsFiles
        } else if recipeCount == 0 {
            self = .needsRecipe
        } else if !isConnected {
            self = .notConnected
        } else {
            self = canConvert ? .ready(camera: camera) : .unavailable(camera: camera)
        }
    }

    /// The bar's mono line. `job` is what a tap develops, such as "2 files   Full size".
    func status(job: String) -> String {
        switch self {
        case .developing: return "Developing   Keep the app open"
        case .resultPending: return "Save the test result first"
        case .needsFiles: return "Step 1   Choose a RAW file"
        case .needsRecipe: return "Step 2   Choose a recipe"
        case .notConnected: return "No camera connected"
        case .unavailable(let camera): return "\(camera)   Not available"
        case .ready(let camera): return "\(camera)   \(job)"
        }
    }

    /// "2 files   Full size", "3 files × 2 recipes   Preview size".
    static func job(fileCount: Int, recipeCount: Int?, fullSize: Bool) -> String {
        let files = "\(fileCount) file\(fileCount == 1 ? "" : "s")"
        let recipes = recipeCount.map { " × \($0) recipe\($0 == 1 ? "" : "s")" } ?? ""
        return "\(files)\(recipes)   \(fullSize ? "Full" : "Preview") size"
    }
}

/// The floating bar of Develop and Test Strips. The develop key stays in reach however long the
/// screen above it gets, and leads to the Camera tab when a camera is all that's missing.
struct DevelopActionBar: View {
    let title: String
    let systemImage: String
    let state: DevelopActionState
    let job: String
    /// Off inside the Camera Test, a sheet that switching tabs behind it wouldn't close.
    var offersConnect = true
    let onDevelop: () -> Void

    @Environment(AppRouter.self) private var router

    var body: some View {
        DSFloatingActionBar(status: state.status(job: job)) {
            if state == .notConnected, offersConnect {
                Button { router.selectedTab = .camera } label: {
                    Label("Connect Camera", systemImage: "cable.connector")
                }
                .buttonStyle(.dsPrimary)
                .accessibilityHint("Opens the Camera tab")
            } else {
                Button(action: onDevelop) {
                    Label(title, systemImage: systemImage)
                        .minimumScaleFactor(0.8)
                }
                .buttonStyle(.dsPrimary)
                .disabled(!isReady)
            }
        }
    }

    private var isReady: Bool {
        if case .ready = state { return true }
        return false
    }
}
