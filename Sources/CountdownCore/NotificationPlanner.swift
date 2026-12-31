import Foundation

public struct PlannedNotification: Equatable, Sendable {
    public let identifier: String
    public let title: String
    public let body: String
    public let fireDate: Date

    public init(identifier: String, title: String, body: String, fireDate: Date) {
        self.identifier = identifier
        self.title = title
        self.body = body
        self.fireDate = fireDate
    }
}

/// Pure planning logic for local notifications. Scheduling itself lives in the app target.
public enum NotificationPlanner {
    public static let identifierPrefix = "countdown."

    public static func identifier(for eventID: UUID, offsetMinutes: Int) -> String {
        "\(identifierPrefix)\(eventID.uuidString).\(offsetMinutes)"
    }

    public static func fireDate(for event: CountdownEvent, offsetMinutes: Int) -> Date {
        event.targetDate.addingTimeInterval(-Double(offsetMinutes) * 60)
    }

    /// Builds every reminder that can still fire after `now`.
    public static func plan(events: [CountdownEvent], now: Date = Date()) -> [PlannedNotification] {
        var planned: [PlannedNotification] = []

        for event in events {
            let offsets = Set(event.reminderOffsets.filter { $0 >= 0 })
            for offset in offsets {
                let fireDate = fireDate(for: event, offsetMinutes: offset)
                guard fireDate > now else { continue }

                let title: String
                let baseBody: String
                if offset == 0 {
                    title = "\(event.emoji) \(event.title) 到时间了"
                    baseBody = "约定的时刻已经到来，去看看它吧。"
                } else {
                    title = "\(event.emoji) \(event.title) 即将到来"
                    baseBody = "\(ReminderFormatter.countdownPhrase(minutesBefore: offset))，记得提前准备。"
                }
                let body = event.note.isEmpty ? baseBody : "\(baseBody)\n\(event.note)"

                planned.append(
                    PlannedNotification(
                        identifier: identifier(for: event.id, offsetMinutes: offset),
                        title: title,
                        body: body,
                        fireDate: fireDate
                    )
                )
            }
        }

        return planned.sorted { lhs, rhs in
            if lhs.fireDate != rhs.fireDate {
                return lhs.fireDate < rhs.fireDate
            }
            return lhs.identifier < rhs.identifier
        }
    }
}
