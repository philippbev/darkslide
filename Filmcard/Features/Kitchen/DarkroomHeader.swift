import SwiftUI

/// The camera as the Darkroom's CAMERA field shows it: a value and an LED in every state, the ones
/// that block a develop included. Speaking only with good news would make the next screen the first
/// to mention a missing camera.
enum DarkroomCameraField: Equatable {
    case noCamera
    case connecting
    case busy(camera: String)
    case ready(camera: String)
    /// Connected to a body whose RAW conversion the app doesn't use.
    case unsupported(camera: String)

    init(status: CameraSession.Status, isConnected: Bool, canConvert: Bool, cameraName: String?) {
        let name = cameraName ?? "Camera"
        if case .connecting = status {
            self = .connecting
        } else if !isConnected {
            // A failed attempt leaves nothing connected. Its reason and the retry live on the Camera
            // tab, so here it reads as no camera.
            self = .noCamera
        } else if !canConvert {
            self = .unsupported(camera: name)
        } else if case .working = status {
            self = .busy(camera: name)
        } else {
            self = .ready(camera: name)
        }
    }

    var value: String {
        switch self {
        case .noCamera: return "None"
        case .connecting: return "Connecting"
        case .busy(let camera), .ready(let camera), .unsupported(let camera): return camera
        }
    }

    /// Lit only when a develop could start.
    var isLit: Bool {
        if case .ready = self { return true }
        return false
    }

    /// A line under the fields for the states the LED alone doesn't explain.
    var note: String? {
        switch self {
        case .busy: return "The camera is working."
        case .unsupported(let camera): return "RAW conversion isn't available for \(camera)."
        case .noCamera, .connecting, .ready: return nil
        }
    }
}

enum DarkroomHeader {
    /// CAMERA and RESULTS. `resultCount` is nil until first counted, which shows a dash rather than
    /// claiming an empty history.
    static func fields(camera: DarkroomCameraField, resultCount: Int?) -> [DSDataField] {
        [DSDataField(label: "Camera", value: camera.value, led: camera.isLit),
         DSDataField(label: "Results", value: resultCount.map(String.init) ?? "—")]
    }
}
