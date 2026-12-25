import UIKit

/// Keeps the screen on while the camera is working. A device that locks itself suspends the app and
/// can take the USB session with it, which in the middle of a write leaves a slot half-written.
@MainActor
enum ScreenAwake {
    static func during<T>(_ work: @MainActor () async -> T) async -> T {
        UIApplication.shared.isIdleTimerDisabled = true
        defer { UIApplication.shared.isIdleTimerDisabled = false }
        return await work()
    }
}
