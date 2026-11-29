import KeyboardShortcuts
import Observation

extension KeyboardShortcuts.Name {
    static let showHistory = Self("showHistory", default: .init(.v, modifiers: [.option]))
}

enum HistoryFilter: String, CaseIterable {
    case all = "All", text = "Text", images = "Images", files = "Files", links = "Links"

    var kinds: Set<ClipKind>? {
        switch self {
        case .all: nil
        case .text: [.text, .richText]
        case .images: [.image]
        case .files: [.files]
        case .links: [.link]
        }
    }
}

@MainActor @Observable
final class HistoryViewModel {
    let store: HistoryStore
    // Only a real change resets the selection: the search field writes its unchanged text back when it
    // gains focus (panel open, ⌘F), which used to jump the selection to the top.
    var query = ""  { didSet { if query != oldValue { selectedIndex = 0; refresh() } } }
    var filter: HistoryFilter = .all { didSet { if filter != oldValue { selectedIndex = 0; refresh() } } }
    var selectedIndex = 0
    var toast: String?
    /// The header is asking "Delete all N?".
    var confirmingClear = false
    var focusTick = 0
    var shortcutText = "⌥V"
    /// The filtered list, rebuilt only when the query, filter or store changes (not on every render or key press).
    private(set) var items: [ClipItem] = []

    init(store: HistoryStore) { self.store = store }

    /// Re-runs the search. Call it after the store changes.
    func refresh() {
        items = store.items(query: query, kinds: filter.kinds)
        selectedIndex = max(0, min(selectedIndex, items.count - 1))
    }

    func reset() {
        query = ""; filter = .all; selectedIndex = 0; toast = nil; confirmingClear = false
        shortcutText = KeyboardShortcuts.getShortcut(for: .showHistory)?.description ?? "⌥V"
        refresh()
        focusTick += 1
    }

    func delete(_ item: ClipItem) {
        store.delete(item)
        refresh()
    }

    func clearAll() {
        store.clearAll()
        confirmingClear = false
        refresh()
    }

    func move(_ delta: Int, count: Int) {
        selectedIndex = max(0, min(count - 1, selectedIndex + delta))
    }

    func selected(in items: [ClipItem]) -> ClipItem? {
        items.indices.contains(selectedIndex) ? items[selectedIndex] : nil
    }
}
