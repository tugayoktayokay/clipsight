import Foundation

public enum ClipOrigin: String, Codable, Equatable, Sendable {
    case clipboard
    case ocr
}

public struct ClipItem: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var text: String
    public var createdAt: Date
    public var isPinned: Bool
    public var origin: ClipOrigin
    public var sourceApp: String?

    public init(
        id: UUID = UUID(),
        text: String,
        createdAt: Date = Date(),
        isPinned: Bool = false,
        origin: ClipOrigin = .clipboard,
        sourceApp: String? = nil
    ) {
        self.id = id
        self.text = text
        self.createdAt = createdAt
        self.isPinned = isPinned
        self.origin = origin
        self.sourceApp = sourceApp
    }

    public var looksLikeCode: Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.contains("{") && trimmed.contains("}")
            || trimmed.contains("func ")
            || trimmed.contains("const ")
            || trimmed.contains("import ")
            || trimmed.contains("def ")
            || trimmed.hasPrefix("http://")
            || trimmed.hasPrefix("https://")
    }
}

public final class ClipboardStore {
    public private(set) var items: [ClipItem] = []
    private let fileURL: URL
    public var maxItems: Int

    public init(fileURL: URL? = nil, maxItems: Int = 150) {
        self.maxItems = max(10, maxItems)
        if let url = fileURL {
            self.fileURL = url
        } else {
            let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            let dir = support.appendingPathComponent("ClipSight", isDirectory: true)
            try? FileManager.default.createDirectory(
                at: dir,
                withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700]
            )
            self.fileURL = dir.appendingPathComponent("history.json")
        }
        load()
    }

    @discardableResult
    public func add(text: String, origin: ClipOrigin = .clipboard, sourceApp: String? = nil) -> ClipItem? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // Deduplicate: move existing identical item to top while preserving pin
        if let idx = items.firstIndex(where: { $0.text == text }) {
            var existing = items.remove(at: idx)
            existing.createdAt = Date()
            if origin == .ocr { existing.origin = .ocr }
            items.insert(existing, at: 0)
            save()
            return existing
        }

        let item = ClipItem(text: text, createdAt: Date(), isPinned: false, origin: origin, sourceApp: sourceApp)
        items.insert(item, at: 0)
        trimToLimit()
        save()
        return item
    }

    public func togglePin(id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].isPinned.toggle()
        save()
    }

    public func delete(id: UUID) {
        items.removeAll { $0.id == id }
        save()
    }

    public func clearUnpinned() {
        items.removeAll { !$0.isPinned }
        save()
    }

    public func search(_ query: String) -> [ClipItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let sorted = items.sorted { lhs, rhs in
            if lhs.isPinned != rhs.isPinned { return lhs.isPinned }
            return lhs.createdAt > rhs.createdAt
        }
        guard !q.isEmpty else { return sorted }
        return sorted.filter {
            $0.text.lowercased().contains(q) || ($0.sourceApp?.lowercased().contains(q) ?? false)
        }
    }

    private func trimToLimit() {
        while items.count > maxItems {
            if let lastUnpinned = items.lastIndex(where: { !$0.isPinned }) {
                items.remove(at: lastUnpinned)
            } else {
                break
            }
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([ClipItem].self, from: data) else {
            return
        }
        items = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            try? data.write(to: fileURL, options: .atomic)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: fileURL.path)
        }
    }
}
