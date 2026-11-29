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
    var query = ""  { didSet { selectedIndex = 0 } }
    var filter: HistoryFilter = .all { didSet { selectedIndex = 0 } }
    var selectedIndex = 0
    var toast: String?
    var focusTick = 0
    var shortcutText = "⌥V"

    init(store: HistoryStore) { self.store = store }

    var items: [ClipItem] { store.items(query: query, kinds: filter.kinds) }

    func reset() {
        query = ""; filter = .all; selectedIndex = 0; toast = nil
        shortcutText = KeyboardShortcuts.getShortcut(for: .showHistory)?.description ?? "⌥V"
        focusTick += 1
    }

    func move(_ delta: Int, count: Int) {
        selectedIndex = max(0, min(count - 1, selectedIndex + delta))
    }

    func selected(in items: [ClipItem]) -> ClipItem? {
        items.indices.contains(selectedIndex) ? items[selectedIndex] : nil
    }
}
