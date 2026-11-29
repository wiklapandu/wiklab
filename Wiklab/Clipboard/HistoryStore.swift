import Foundation
import Observation
import SwiftData

@MainActor @Observable
final class HistoryStore {
    private let context: ModelContext
    /// Bumped on every change so views that call `items`/`recent` refresh.
    private(set) var revision = 0
    /// Cached row count, refreshed on every save, so views can read it freely.
    private(set) var count = 0

    init(context: ModelContext) {
        self.context = context
        count = fetchCount()
    }

    func add(_ c: CapturedClip, isCut: Bool) {
        let hash = c.contentHash
        var d = FetchDescriptor<ClipItem>(predicate: #Predicate { $0.contentHash == hash })
        d.fetchLimit = 1
        if let existing = try? context.fetch(d).first {
            existing.createdAt = .now
            existing.isCut = isCut
            save()
            return
        }
        // shortcut: the PNG write (≤ 20 MB) stays on the main thread; move it off-main if large copies still stutter.
        let imageName = c.imagePNG.flatMap { try? ImageStore.save($0) }
        context.insert(ClipItem(from: c, imageFileName: imageName, isCut: isCut))
        guard save() else {
            if let imageName { ImageStore.delete(imageName) }   // don't leave an orphaned image behind
            return
        }
        trim()
    }

    func trim() {
        let excess = count - Preferences.maxItems
        guard excess > 0 else { return }
        var d = FetchDescriptor<ClipItem>(sortBy: [SortDescriptor(\.createdAt)])
        d.fetchLimit = excess
        for item in (try? context.fetch(d)) ?? [] { remove(item) }
        save()
    }

    /// `kinds == nil` means all kinds.
    func items(query: String, kinds: Set<ClipKind>? = nil) -> [ClipItem] {
        _ = revision
        let all = (try? context.fetch(FetchDescriptor<ClipItem>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))) ?? []
        let q = query.trimmingCharacters(in: .whitespaces)
        return all.filter { item in
            if let kinds, !kinds.contains(item.kind) { return false }
            if q.isEmpty { return true }
            return (item.text?.localizedStandardContains(q) ?? false)
                || (item.sourceAppName?.localizedStandardContains(q) ?? false)
        }
    }

    /// The newest `limit` items, fetched with a limit (for the menu).
    func recent(_ limit: Int) -> [ClipItem] {
        _ = revision
        var d = FetchDescriptor<ClipItem>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        d.fetchLimit = limit
        return (try? context.fetch(d)) ?? []
    }

    func touch(_ item: ClipItem) {
        item.createdAt = .now
        save()
    }

    func delete(_ item: ClipItem) {
        remove(item)
        save()
    }

    func clearAll() {
        for item in (try? context.fetch(FetchDescriptor<ClipItem>())) ?? [] { context.delete(item) }
        save()
        ImageStore.deleteAll()   // also removes images no row points to any more
    }

    private func remove(_ item: ClipItem) {
        if let name = item.imageFileName { ImageStore.delete(name) }
        context.delete(item)
    }

    @discardableResult
    private func save() -> Bool {
        var ok = true
        do { try context.save() } catch { context.rollback(); ok = false }
        count = fetchCount()
        revision += 1
        return ok
    }

    private func fetchCount() -> Int { (try? context.fetchCount(FetchDescriptor<ClipItem>())) ?? 0 }
}
