import SwiftData

extension PersistentModel {
    /// True once a deletion of this model was saved. Reading a stored property then stops the app,
    /// and SwiftUI can run the body of a row or a screen once more after its model went.
    ///
    /// Also true for a model that was never inserted, so only views of stored models may ask.
    var isGoneFromStore: Bool { modelContext == nil }
}
