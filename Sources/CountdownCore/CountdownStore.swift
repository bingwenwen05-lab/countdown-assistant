import Foundation
import Combine

public protocol CountdownNotificationScheduling: AnyObject {
    func reschedule(events: [CountdownEvent], now: Date)
}

public enum CountdownStoreError: Error, LocalizedError, Equatable {
    case notFound
    case persistenceFailed(String)

    public var errorDescription: String? {
        switch self {
        case .notFound:
            return "这个倒计时已经不存在了。"
        case .persistenceFailed(let reason):
            return "保存失败：\(reason)"
        }
    }
}

/// Owns the list of countdowns, persists it as JSON, and asks the notification
/// scheduler to resync after every change.
public final class CountdownStore: ObservableObject {
    @Published public private(set) var events: [CountdownEvent] = []
    @Published public private(set) var loadError: String?

    public let fileURL: URL

    private let scheduler: CountdownNotificationScheduling?
    private let nowProvider: () -> Date
    private let fileManager: FileManager

    private struct StoredFile: Codable {
        var schemaVersion: Int
        var events: [CountdownEvent]
    }

    public init(
        fileURL: URL? = nil,
        notificationScheduler: CountdownNotificationScheduling? = nil,
        now: @escaping () -> Date = Date.init,
        fileManager: FileManager = .default
    ) {
        self.fileURL = fileURL ?? Self.defaultFileURL(fileManager: fileManager)
        self.scheduler = notificationScheduler
        self.nowProvider = now
        self.fileManager = fileManager
        load()
    }

    public static func defaultFileURL(fileManager: FileManager = .default) -> URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.homeDirectoryForCurrentUser
                .appendingPathComponent("Library", isDirectory: true)
                .appendingPathComponent("Application Support", isDirectory: true)
        return base
            .appendingPathComponent("CountdownAssistant", isDirectory: true)
            .appendingPathComponent("countdowns.json", isDirectory: false)
    }

    // MARK: - Mutations

    @discardableResult
    public func add(_ draft: CountdownDraft, now: Date? = nil) throws -> CountdownEvent {
        let current = now ?? nowProvider()
        let normalized = try CountdownValidator.validate(draft, now: current)
        let event = CountdownEvent(
            title: normalized.title,
            targetDate: normalized.targetDate,
            note: normalized.note,
            emoji: normalized.emoji,
            reminderOffsets: normalized.reminderOffsets,
            createdAt: current
        )
        try commit(events + [event], now: current)
        return event
    }

    @discardableResult
    public func update(_ id: UUID, with draft: CountdownDraft, now: Date? = nil) throws -> CountdownEvent {
        let current = now ?? nowProvider()
        guard let index = events.firstIndex(where: { $0.id == id }) else {
            throw CountdownStoreError.notFound
        }
        let normalized = try CountdownValidator.validate(draft, now: current)
        let existing = events[index]
        let updatedEvent = CountdownEvent(
            id: existing.id,
            title: normalized.title,
            targetDate: normalized.targetDate,
            note: normalized.note,
            emoji: normalized.emoji,
            reminderOffsets: normalized.reminderOffsets,
            createdAt: existing.createdAt
        )
        var updated = events
        updated[index] = updatedEvent
        try commit(updated, now: current)
        return updatedEvent
    }

    public func delete(_ id: UUID, now: Date? = nil) throws {
        guard events.contains(where: { $0.id == id }) else { return }
        let current = now ?? nowProvider()
        try commit(events.filter { $0.id != id }, now: current)
    }

    // MARK: - Persistence

    private func load() {
        guard fileManager.fileExists(atPath: fileURL.path) else {
            events = []
            loadError = nil
            scheduler?.reschedule(events: events, now: nowProvider())
            return
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let stored = try decoder.decode(StoredFile.self, from: data)
            events = Self.sorted(stored.events)
            loadError = nil
        } catch {
            events = []
            if let backupName = backupUnreadableFile() {
                loadError = "读取倒计时数据失败，原文件已备份为 \(backupName)。"
            } else {
                loadError = "读取倒计时数据失败：\(error.localizedDescription)"
            }
        }
        scheduler?.reschedule(events: events, now: nowProvider())
    }

    private func commit(_ updated: [CountdownEvent], now: Date) throws {
        let ordered = Self.sorted(updated)
        do {
            try persist(ordered)
        } catch {
            throw CountdownStoreError.persistenceFailed(error.localizedDescription)
        }
        events = ordered
        scheduler?.reschedule(events: ordered, now: now)
    }

    private func persist(_ events: [CountdownEvent]) throws {
        let directory = fileURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(StoredFile(schemaVersion: 1, events: events))
        try data.write(to: fileURL, options: .atomic)
    }

    private func backupUnreadableFile() -> String? {
        let stem = fileURL.deletingPathExtension().lastPathComponent
        let stamp = Int(Date().timeIntervalSince1970)
        let suffix = UUID().uuidString.prefix(6)
        let backupURL = fileURL.deletingLastPathComponent()
            .appendingPathComponent("\(stem).corrupt-\(stamp)-\(suffix).json")
        do {
            try fileManager.copyItem(at: fileURL, to: backupURL)
            return backupURL.lastPathComponent
        } catch {
            return nil
        }
    }

    private static func sorted(_ events: [CountdownEvent]) -> [CountdownEvent] {
        events.sorted { lhs, rhs in
            if lhs.targetDate != rhs.targetDate {
                return lhs.targetDate < rhs.targetDate
            }
            if lhs.createdAt != rhs.createdAt {
                return lhs.createdAt < rhs.createdAt
            }
            return lhs.id.uuidString < rhs.id.uuidString
        }
    }
}
