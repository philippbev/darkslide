import SwiftData

extension ModelContext {
    /// Saves a change the user just made. Left to autosave, it takes ten seconds and more to reach
    /// the store, and an app that is force-quit before that has lost it at the next launch.
    ///
    /// Silent on failure: the change stays pending and the next save tries again.
    func saveNow() {
        do {
            try save()
        } catch {
            AppLog.error(.data, "Saving a change failed — \(AppLog.bounded(error))")
        }
    }

    /// Deletes what the user asked to delete and saves at once.
    func deleteNow(_ models: [any PersistentModel]) {
        for model in models { delete(model) }
        saveNow()
    }
}
