import Foundation

/// What the push history in a compatibility report says each slot held before its last push: the
/// source of the free per-slot undo, with no file involved.
///
/// Clear Diagnostics reduces every push record to its drift baseline (`stripToDriftBaseline()`),
/// which drops the bytes and name this reads, so after a clear there is no undo. An exported
/// `CameraBackup` is the durable copy.
struct SlotHistory {
    let report: CameraCompatibilityReport?

    /// The name the last push to this slot replaced: the same push `lastPushPriorBytes` reads, but
    /// answered even when there are no bytes to put back.
    ///
    /// Without it an undo puts the settings back under the name the push left, so the slot holds
    /// its old settings while still calling itself "CT Colour", which reads as a failed restore.
    /// "" is a real answer: the slot had no name, and the undo writes the empty name back. Nil
    /// means there is no push, or the name wasn't read before it.
    func lastPushPriorName(forSlot slot: Int) -> String? {
        lastPush(forSlot: slot)?.nameBefore
    }

    /// What an undo writes as the slot's name: the name the push replaced, "" included. An
    /// unnamed bank shows as CUSTOM *n* in the camera's menu (zgrimz/fujifilm-ptp-reference
    /// `docs/03-encodings.md#0xd18d-bank-name`). Not the slot's current name, which after a push is
    /// the name the push wrote (falling back to that leaves a bank of factory defaults called
    /// "CT Mono"), and not `CameraSlotName.fallbackName`, which is "Recipe" and would claim there
    /// is one. Only a name that was never read falls back to "C*n*".
    func undoName(forSlot slot: Int) -> String {
        lastPushPriorName(forSlot: slot) ?? "C\(slot)"
    }

    /// What a slot held before the last push to it, by property code. After a push that was cut off
    /// and tried again, what it held before the first try (`lastPush`). Nil when there is nothing to put
    /// back: no push, a push recorded as into an empty slot, or one that failed before it read the
    /// slot.
    func lastPushPriorBytes(forSlot slot: Int) -> [UInt16: Data]? {
        // Only records from earlier builds say `slotWasEmpty`; current pushes never set it true.
        // Absent bytes mean the push never read the slot, not that the slot was empty.
        guard let push = lastPush(forSlot: slot), push.slotWasEmpty != true,
              let before = push.slotBefore, !before.isEmpty else { return nil }
        let out = PTPHex.propertyBytes(before)
        return out.isEmpty ? nil : out
    }

    /// The push an undo goes back to the start of: the most recent real push to this slot, not a
    /// restore and not a Clear-Diagnostics baseline.
    ///
    /// A push that changed nothing is passed over while there is one that did, because a refused
    /// select or a busy camera must not take away the undo of the push before it.
    ///
    /// When the write before it was cut off part-way, this is that earlier one, and so on back. The
    /// slot held a half-written mix when the push was tried again, so the later record's
    /// `slotBefore` is the mix, and only the first try's is the user's own recipe.
    private func lastPush(forSlot slot: Int) -> CameraCompatibilityReport.PushRecord? {
        let records = (report?.pushes ?? []).filter { $0.slot == slot && $0.baselineOnly != true }
        let writes = records.filter(Self.changedTheSlot)
        guard let last = writes.lastIndex(where: { $0.kind == nil }) else {
            return records.last { $0.kind == nil }
        }
        var start = writes[last]
        for earlier in writes[..<last].reversed() {
            guard Self.wasCutOff(earlier), Self.explains(start, by: earlier) else { break }
            start = earlier
        }
        return start
    }

    private static func changedTheSlot(_ push: CameraCompatibilityReport.PushRecord) -> Bool {
        push.outcome != .notWritten || push.nameWritten
            || push.fields.contains { ["written", "unverified", "outcome_unknown"].contains($0.outcome) }
    }

    /// Whether the push ended with writes it never sent or never got an answer to. One that sent
    /// everything and only couldn't be read back left a whole recipe, not a mix.
    private static func wasCutOff(_ push: CameraCompatibilityReport.PushRecord) -> Bool {
        push.fields.contains { $0.outcome == "notAttempted" || $0.outcome == "outcome_unknown" }
    }

    /// Whether what `later` found in the slot is what `earlier` left there: each setting either the
    /// one the slot had or one `earlier` was writing. Anything else was set on the camera in
    /// between, and is what the user would want back.
    private static func explains(_ later: CameraCompatibilityReport.PushRecord,
                                 by earlier: CameraCompatibilityReport.PushRecord) -> Bool {
        guard let original = earlier.slotBefore, !original.isEmpty, let found = later.slotBefore else { return false }
        return found.allSatisfy { code, value in
            if original[code] == value { return true }
            let sent = earlier.fields.filter { $0.code == code }.compactMap(\.wrote)
            // Grain Off is written as 1 and reads back as 6 or 7 (`FujiEncoding`).
            let isGrainOff = code == PTPHex.code(FujiPTP.PresetProp.grain.rawValue)
                && sent.contains("0100") && ["0600", "0700"].contains(value)
            return sent.contains(value) || isGrainOff
        }
    }
}
