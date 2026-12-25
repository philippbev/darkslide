import Foundation

/// Where the latest report lives on disk: the App Group container, next to the logs, so it survives
/// disconnect, relaunch and — when the session ends in one — a crash. One file holds the newest
/// report; the JSON carries its own timestamps. A second holds the last report of a real camera with
/// a push history, so that a connect to something else doesn't cost the user their undo.
enum CameraReportStore {
    static var directoryURL: URL? {
        SharedContainer.url?
            .appendingPathComponent("Reports", isDirectory: true)
    }

    static var latestURL: URL? { directoryURL?.appendingPathComponent("camera-compatibility-latest.json") }

    static var previousURL: URL? { directoryURL?.appendingPathComponent("camera-compatibility-previous.json") }

    @discardableResult
    static func save(_ report: CameraCompatibilityReport) -> URL? { write(report, to: latestURL) }

    /// Called as a session begins, before its fresh report replaces the newest one. That report is
    /// adopted only when the same body connects next, in the same USB mode: the Demo Camera, a
    /// second body or this one in Card Reader mode would otherwise overwrite the only copy of what
    /// each slot held before a push. The demo's own pushes are never worth keeping.
    static func setAsideLatest() {
        guard let latest = loadLatest(), latest.camera.transport != "demo",
              latest.pushes?.isEmpty == false else { return }
        write(latest, to: previousURL)
    }

    @discardableResult
    private static func write(_ report: CameraCompatibilityReport, to url: URL?) -> URL? {
        guard let dir = directoryURL, let url else { return nil }
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try report.json.write(to: url, options: .atomic)
            return url
        } catch {
            AppLog.error(.camera, "Report: could not save the compatibility report — \(AppLog.bounded(error))")
            return nil
        }
    }

    static func loadLatest() -> CameraCompatibilityReport? { load(latestURL) }

    /// The report `setAsideLatest` kept.
    static func loadPrevious() -> CameraCompatibilityReport? { load(previousURL) }

    private static func load(_ url: URL?) -> CameraCompatibilityReport? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        do {
            return try CameraCompatibilityReport.decode(data)
        } catch {
            AppLog.error(.camera, "Report: the saved compatibility report could not be decoded — \(AppLog.bounded(error))")
            return nil
        }
    }

    /// What Clear Diagnostics calls: keep the drift baseline, drop everything else, in the report
    /// set aside as well. Deletes a file outright when there is no applied push to keep a baseline
    /// for — a report with nothing in it is not worth a file.
    static func stripLatestToDriftBaseline() {
        for url in [latestURL, previousURL] {
            guard var report = load(url) else {
                // One that no longer decodes still holds slot contents.
                delete(url)
                continue
            }
            report.stripToDriftBaseline()
            if report.pushes == nil { delete(url) } else { write(report, to: url) }
        }
    }

    /// Delete the stored report, and the one set aside. The file outlives the camera being unplugged
    /// by design — that is what lets a user write up a problem after they have packed the camera
    /// away — so the slot contents it carries stay on disk until this runs.
    static func deleteLatest() {
        delete(latestURL)
        delete(previousURL)
    }

    private static func delete(_ url: URL?) {
        guard let url else { return }
        try? FileManager.default.removeItem(at: url)
    }
}
