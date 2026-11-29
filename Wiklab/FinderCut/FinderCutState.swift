import Foundation

struct FinderCutState {
    enum Key { case cmdX, cmdC, cmdV, escape, other }
    enum Action: Equatable { case passThrough, rewriteToCopy, rewriteToMove }
    enum Phase: Equatable {
        case idle
        case armed(before: Int, at: Date)  // ⌘X seen; waiting for Finder's copy to bump changeCount
        case cut(count: Int)               // Finder's copy landed at this changeCount
    }
    private(set) var phase: Phase = .idle
    static let armTimeout: TimeInterval = 1.0

    var isCutPending: Bool { if case .idle = phase { return false }; return true }

    /// Called by KeyTap for every key-down while the feature is enabled.
    mutating func handle(_ key: Key, finderIsFront: Bool, editingText: Bool,
                         changeCount: Int, now: Date) -> Action {
        guard finderIsFront, !editingText else { return .passThrough }
        resolveArmed(changeCount: changeCount, now: now)
        switch key {
        case .cmdX:
            phase = .armed(before: changeCount, at: now)
            return .rewriteToCopy
        case .cmdC, .escape:
            phase = .idle
            return .passThrough
        case .cmdV:
            if case .cut(let c) = phase, c == changeCount {
                phase = .idle
                return .rewriteToMove
            }
            return .passThrough
        case .other:
            return .passThrough
        }
    }

    /// Called by PasteboardWatcher whenever changeCount moves.
    mutating func pasteboardChanged(to count: Int, now: Date) {
        switch phase {
        case .armed(let before, let at):
            if count > before, now.timeIntervalSince(at) <= Self.armTimeout { phase = .cut(count: count) }
            else { phase = .idle }
        case .cut(let c) where c != count:
            phase = .idle           // something else was copied: cancel the cut
        default: break
        }
    }

    private mutating func resolveArmed(changeCount: Int, now: Date) {
        guard case .armed(let before, let at) = phase else { return }
        if changeCount > before { phase = .cut(count: changeCount) }
        else if now.timeIntervalSince(at) > Self.armTimeout { phase = .idle } // ⌘X with nothing selected
    }
}
