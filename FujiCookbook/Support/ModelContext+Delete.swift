import SwiftData

extension ModelContext {
    /// Deletes what the user asked to delete and saves at once. Left to autosave, an app that is
    /// force-quit right after shows it again at the next launch.
    ///
    /// Silent on failure: the deletion stays pending and the next save tries again.
    func deleteNow(_ models: [any PersistentModel]) {
        for model in models { delete(model) }
        do {
            try save()
        } catch {
            AppLog.error(.data, "Saving a deletion failed — \(AppLog.bounded(error))")
        }
    }
}
