import Foundation

public enum CountdownOrdering {
    /// Future countdowns, nearest first.
    public static func upcoming(_ events: [CountdownEvent], now: Date) -> [CountdownEvent] {
        events
            .filter { $0.targetDate > now }
            .sorted { lhs, rhs in
                if lhs.targetDate != rhs.targetDate {
                    return lhs.targetDate < rhs.targetDate
                }
                if lhs.createdAt != rhs.createdAt {
                    return lhs.createdAt < rhs.createdAt
                }
                return lhs.id.uuidString < rhs.id.uuidString
            }
    }

    /// Reached countdowns, most recently reached first.
    public static func ended(_ events: [CountdownEvent], now: Date) -> [CountdownEvent] {
        events
            .filter { $0.targetDate <= now }
            .sorted { lhs, rhs in
                if lhs.targetDate != rhs.targetDate {
                    return lhs.targetDate > rhs.targetDate
                }
                if lhs.createdAt != rhs.createdAt {
                    return lhs.createdAt > rhs.createdAt
                }
                return lhs.id.uuidString < rhs.id.uuidString
            }
    }

    public static func nextEvent(in events: [CountdownEvent], now: Date) -> CountdownEvent? {
        upcoming(events, now: now).first
    }

    public static func sortedForDisplay(_ events: [CountdownEvent], now: Date) -> [CountdownEvent] {
        upcoming(events, now: now) + ended(events, now: now)
    }
}

public struct MenuBarSummary: Equatable, Sendable {
    public let title: String
    public let tooltip: String
    public let accessibilityLabel: String
}

public enum CountdownMenuBar {
    public static let maxNameLength = 6

    /// The text shown next to the hourglass in the macOS menu bar.
    public static func summary(events: [CountdownEvent], now: Date) -> MenuBarSummary {
        if events.isEmpty {
            return MenuBarSummary(
                title: "添加倒计时",
                tooltip: "倒计时小助手 · 点击添加第一个倒计时",
                accessibilityLabel: "倒计时小助手，暂无倒计时"
            )
        }
        guard let next = CountdownOrdering.nextEvent(in: events, now: now) else {
            return MenuBarSummary(
                title: "已结束",
                tooltip: "倒计时小助手 · 所有倒计时都已到达",
                accessibilityLabel: "倒计时小助手，所有倒计时都已到达"
            )
        }
        let name = truncated(next.title, maxLength: maxNameLength)
        let remaining = CountdownMath.remaining(until: next.targetDate, from: now)
        return MenuBarSummary(
            title: "\(name) \(remaining)",
            tooltip: "\(next.emoji) \(next.title) · 还有 \(remaining)",
            accessibilityLabel: "倒计时小助手，\(next.title) 还有 \(remaining)"
        )
    }

    public static func truncated(_ title: String, maxLength: Int) -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard maxLength > 0 else { return "" }
        guard trimmed.count > maxLength else { return trimmed }
        guard maxLength > 1 else { return String(trimmed.prefix(maxLength)) }
        return String(trimmed.prefix(maxLength - 1)) + "…"
    }
}
