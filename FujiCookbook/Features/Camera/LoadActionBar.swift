import SwiftUI

/// What the bar under a recipe or a roll offers: loading it, or the step that has to come first.
enum LoadActionState: Equatable {
    /// Nothing to load, whatever the camera; the text says how to change that.
    case nothingToLoad(String)
    case notConnected
    /// Connected to a body the app can't write to, and why.
    case blocked(camera: String, reason: String)
    case ready(camera: String)

    /// `emptyNote` is set when there is nothing to load. It comes first: connecting a camera
    /// wouldn't help.
    init(emptyNote: String?, isConnected: Bool, canPush: Bool, cameraName: String?, blockReason: String?) {
        if let emptyNote {
            self = .nothingToLoad(emptyNote)
        } else if !isConnected {
            self = .notConnected
        } else if canPush {
            self = .ready(camera: cameraName ?? "Camera")
        } else {
            self = .blocked(camera: cameraName ?? "Camera",
                            reason: blockReason ?? "Push isn't available for \(cameraName ?? "this camera").")
        }
    }

    /// The bar's mono line: "X100VI   Write  Read back  Verify" is what a push does, and to which
    /// camera.
    var status: String {
        switch self {
        case .nothingToLoad(let note): return note
        case .notConnected: return "No camera connected"
        case .blocked(let camera, _): return "\(camera)   Read only"
        case .ready(let camera): return "\(camera)   Write  Read back  Verify"
        }
    }
}

/// The floating bar of a recipe's and a roll's detail: share, and load onto the camera. Without a
/// camera the wide key leads to the Camera tab instead of sitting there dimmed over a second row
/// that does, so the bar stays low on the iPhone Duo's short screens.
struct LoadActionBar: View {
    let title: String
    /// Set when there is nothing to load, with what to do about it.
    var emptyNote: String?
    var canShare = true
    let onShare: () -> Void
    let onLoad: () -> Void

    @Environment(CameraServices.self) private var camera
    @Environment(AppRouter.self) private var router

    private var state: LoadActionState {
        LoadActionState(emptyNote: emptyNote,
                        isConnected: camera.session.isConnected,
                        canPush: camera.slotWriter.canPush,
                        cameraName: camera.session.model?.displayName,
                        blockReason: camera.slotWriter.pushBlockReason)
    }

    var body: some View {
        let state = state
        DSFloatingActionBar(status: state.status) {
            HStack(spacing: DSSpacing.m) {
                // An icon key, so the primary key keeps its whole label at every text size.
                DSIconKey(systemImage: "square.and.arrow.up", label: "Share", action: onShare)
                    .disabled(!canShare)
                if state == .notConnected {
                    Button { router.selectedTab = .camera } label: {
                        Label("Connect Camera", systemImage: "cable.connector")
                    }
                    .buttonStyle(.dsPrimary)
                    .accessibilityHint("Opens the Camera tab")
                } else {
                    Button(action: onLoad) {
                        Label(title, systemImage: "arrow.up.to.line")
                            .minimumScaleFactor(0.8)
                    }
                    .buttonStyle(.dsPrimary)
                    .disabled(!isReady(state))
                }
            }
            if case .blocked(_, let reason) = state {
                Text(reason)
                    .font(DSFont.subhead)
                    .foregroundStyle(DSColor.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func isReady(_ state: LoadActionState) -> Bool {
        if case .ready = state { return true }
        return false
    }
}
