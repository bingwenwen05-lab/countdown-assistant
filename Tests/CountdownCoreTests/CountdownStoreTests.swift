import XCTest
@testable import CountdownCore

private final class SpyScheduler: CountdownNotificationScheduling {
    private(set) var calls: [(events: [CountdownEvent], now: Date)] = []

    func reschedule(events: [CountdownEvent], now: Date) {
        calls.append((events, now))
    }
}

final class CountdownStoreTests: XCTestCase {
    private let base = Date(timeIntervalSince1970: 1_700_000_000)

    private func makeStore(
        scheduler: SpyScheduler? = nil,
        now: Date? = nil
    ) -> (store: CountdownStore, fileURL: URL) {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("CountdownStoreTests-\(UUID().uuidString)", isDirectory: true)
        let fileURL = directory.appendingPathComponent("countdowns.json", isDirectory: false)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        let store = CountdownStore(
            fileURL: fileURL,
            notificationScheduler: scheduler,
            now: { now ?? self.base }
        )
        return (store, fileURL)
    }

    private func draft(
        _ title: String,
        targetOffset: TimeInterval,
        note: String = "",
        emoji: String = "🎯",
        offsets: [Int] = [0]
    ) -> CountdownDraft {
        CountdownDraft(
            title: title,
            targetDate: base.addingTimeInterval(targetOffset),
            note: note,
            emoji: emoji,
            reminderOffsets: offsets
        )
    }

    func testEmptyStoreStartsClean() {
        let scheduler = SpyScheduler()
        let (store, _) = makeStore(scheduler: scheduler, now: base)
        XCTAssertTrue(store.events.isEmpty)
        XCTAssertNil(store.loadError)
        XCTAssertEqual(scheduler.calls.count, 1)
        XCTAssertTrue(scheduler.calls[0].events.isEmpty)
        XCTAssertEqual(scheduler.calls[0].now, base)
    }

    func testAddNormalizesPersistsAndSurvivesReload() throws {
        let scheduler = SpyScheduler()
        let (store, fileURL) = makeStore(scheduler: scheduler, now: base)
        let saved = try store.add(
            CountdownDraft(
                title: "  旅行  ",
                targetDate: base.addingTimeInterval(10 * 86_400),
                note: "  带护照  ",
                emoji: "✈️",
                reminderOffsets: [60, 0, 10, 10]
            )
        )

        XCTAssertEqual(saved.title, "旅行")
        XCTAssertEqual(saved.note, "带护照")
        XCTAssertEqual(saved.emoji, "✈️")
        XCTAssertEqual(saved.reminderOffsets, [0, 10, 60])
        XCTAssertEqual(saved.createdAt, base)
        XCTAssertEqual(saved.targetDate, base.addingTimeInterval(10 * 86_400))
        XCTAssertEqual(store.events, [saved])
        XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path))
        XCTAssertEqual(scheduler.calls.count, 2)
        XCTAssertEqual(scheduler.calls.last?.events, [saved])

        let reloaded = CountdownStore(fileURL: fileURL, now: { self.base })
        XCTAssertEqual(reloaded.events, [saved])
        XCTAssertNil(reloaded.loadError)
    }

    func testEventsAreSortedByTargetDate() throws {
        let (store, fileURL) = makeStore(now: base)
        let later = try store.add(draft("稍后", targetOffset: 7_200))
        let sooner = try store.add(draft("最近", targetOffset: 3_600))
        XCTAssertEqual(store.events.map(\.id), [sooner.id, later.id])

        let reloaded = CountdownStore(fileURL: fileURL, now: { self.base })
        XCTAssertEqual(reloaded.events.map(\.id), [sooner.id, later.id])
    }

    func testUpdatePreservesIdentityAndCreatedAt() throws {
        let scheduler = SpyScheduler()
        let (store, fileURL) = makeStore(scheduler: scheduler, now: base)
        let original = try store.add(draft("原名称", targetOffset: 3_600, note: "旧备注", offsets: [0]))

        // Simulate time passing before the edit.
        let editTime = base.addingTimeInterval(600)
        let revised = try store.update(
            original.id,
            with: CountdownDraft(
                title: "新名称",
                targetDate: base.addingTimeInterval(86_400),
                note: "新备注",
                emoji: "🎂",
                reminderOffsets: [10, 0, 1440, 10]
            ),
            now: editTime
        )

        XCTAssertEqual(revised.id, original.id)
        XCTAssertEqual(revised.createdAt, base)
        XCTAssertEqual(revised.title, "新名称")
        XCTAssertEqual(revised.targetDate, base.addingTimeInterval(86_400))
        XCTAssertEqual(revised.note, "新备注")
        XCTAssertEqual(revised.emoji, "🎂")
        XCTAssertEqual(revised.reminderOffsets, [0, 10, 1440])
        XCTAssertEqual(store.events, [revised])
        XCTAssertEqual(scheduler.calls.last?.now, editTime)
        XCTAssertEqual(scheduler.calls.last?.events, [revised])

        let reloaded = CountdownStore(fileURL: fileURL, now: { self.base })
        XCTAssertEqual(reloaded.events, [revised])
    }

    func testUpdateRejectsUnknownIDAndInvalidDraftWithoutTouchingDisk() throws {
        let scheduler = SpyScheduler()
        let (store, _) = makeStore(scheduler: scheduler, now: base)
        let original = try store.add(draft("原始", targetOffset: 3_600))
        let callsBefore = scheduler.calls.count

        XCTAssertThrowsError(try store.update(UUID(), with: draft("不存在", targetOffset: 3_600))) { error in
            XCTAssertEqual(error as? CountdownStoreError, .notFound)
        }

        XCTAssertThrowsError(try store.update(original.id, with: draft("过去", targetOffset: -1))) { error in
            XCTAssertEqual(error as? CountdownValidationError, .targetNotInFuture)
        }
        XCTAssertThrowsError(try store.update(original.id, with: draft("   ", targetOffset: 3_600))) { error in
            XCTAssertEqual(error as? CountdownValidationError, .emptyTitle)
        }

        XCTAssertEqual(store.events, [original])
        XCTAssertEqual(scheduler.calls.count, callsBefore)
    }

    func testAddRejectsInvalidDraftAndDoesNotCreateFile() {
        let scheduler = SpyScheduler()
        let (store, fileURL) = makeStore(scheduler: scheduler, now: base)
        let callsBefore = scheduler.calls.count

        XCTAssertThrowsError(try store.add(draft("", targetOffset: 3_600))) { error in
            XCTAssertEqual(error as? CountdownValidationError, .emptyTitle)
        }
        XCTAssertThrowsError(try store.add(draft("过去", targetOffset: -10))) { error in
            XCTAssertEqual(error as? CountdownValidationError, .targetNotInFuture)
        }

        XCTAssertTrue(store.events.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
        XCTAssertEqual(scheduler.calls.count, callsBefore)
    }

    func testDeleteRemovesPersistsAndSchedules() throws {
        let scheduler = SpyScheduler()
        let (store, fileURL) = makeStore(scheduler: scheduler, now: base)
        let first = try store.add(draft("一", targetOffset: 3_600))
        let second = try store.add(draft("二", targetOffset: 7_200))
        let callsBefore = scheduler.calls.count

        try store.delete(first.id)
        XCTAssertEqual(store.events, [second])
        XCTAssertEqual(scheduler.calls.count, callsBefore + 1)
        XCTAssertEqual(scheduler.calls.last?.events, [second])

        // Deleting a missing event is a harmless no-op.
        try store.delete(UUID())
        XCTAssertEqual(scheduler.calls.count, callsBefore + 1)

        let reloaded = CountdownStore(fileURL: fileURL, now: { self.base })
        XCTAssertEqual(reloaded.events, [second])
    }

    func testUnreadableDataFileIsBackedUpAndReported() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("CountdownStoreTests-\(UUID().uuidString)", isDirectory: true)
        let fileURL = directory.appendingPathComponent("countdowns.json", isDirectory: false)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("this is not json".utf8).write(to: fileURL)

        let store = CountdownStore(fileURL: fileURL, now: { self.base })
        XCTAssertTrue(store.events.isEmpty)
        XCTAssertNotNil(store.loadError)
        XCTAssertTrue(store.loadError?.contains("已备份") == true)
        XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path))

        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        let backups = names.filter { $0.hasPrefix("countdowns.corrupt-") && $0.hasSuffix(".json") }
        XCTAssertEqual(backups.count, 1)
        let backupData = try Data(contentsOf: directory.appendingPathComponent(backups[0]))
        XCTAssertEqual(String(data: backupData, encoding: .utf8), "this is not json")

        // The store remains usable: a new event replaces the unreadable file but keeps the backup.
        let saved = try store.add(draft("重新开始", targetOffset: 3_600))
        XCTAssertEqual(store.events, [saved])
        let namesAfterSave = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        XCTAssertTrue(namesAfterSave.contains(backups[0]))
        let reloaded = CountdownStore(fileURL: fileURL, now: { self.base })
        XCTAssertEqual(reloaded.events, [saved])
        XCTAssertNil(reloaded.loadError)
    }

    func testPersistenceFailureSurfacesAsStoreError() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("CountdownStoreTests-\(UUID().uuidString)", isDirectory: true)
        // Point the store at a directory so writing the JSON file cannot succeed.
        let fileURL = directory.appendingPathComponent("countdowns.json", isDirectory: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        try FileManager.default.createDirectory(at: fileURL, withIntermediateDirectories: true)

        let store = CountdownStore(fileURL: fileURL, now: { self.base })
        XCTAssertThrowsError(try store.add(draft("写不进去", targetOffset: 3_600))) { error in
            guard let storeError = error as? CountdownStoreError,
                  case .persistenceFailed = storeError else {
                XCTFail("Expected persistenceFailed, got \(error)")
                return
            }
        }
        XCTAssertTrue(store.events.isEmpty)
    }
}
