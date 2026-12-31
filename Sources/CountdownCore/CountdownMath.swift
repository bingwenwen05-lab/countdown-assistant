import Foundation

public struct CountdownParts: Equatable, Sendable {
    public let totalSeconds: Int
    public let days: Int
    public let hours: Int
    public let minutes: Int
    public let seconds: Int
    public let isReached: Bool
}

public enum CountdownMath {
    /// Splits the time until `targetDate` into day/hour/minute/second parts.
    ///
    /// A partial second still counts as a whole second, so a countdown reads
    /// `00:00:01` until the target moment is actually reached.
    public static func parts(until targetDate: Date, from now: Date) -> CountdownParts {
        let interval = targetDate.timeIntervalSince(now)
        guard interval > 0 else {
            return CountdownParts(
                totalSeconds: 0,
                days: 0,
                hours: 0,
                minutes: 0,
                seconds: 0,
                isReached: true
            )
        }
        let total = Int(ceil(interval))
        let days = total / 86_400
        let hours = (total % 86_400) / 3_600
        let minutes = (total % 3_600) / 60
        let seconds = total % 60
        return CountdownParts(
            totalSeconds: total,
            days: days,
            hours: hours,
            minutes: minutes,
            seconds: seconds,
            isReached: false
        )
    }

    /// "2天 03:04:05" or "03:04:05" for a future target. A reached target reads "00:00:00".
    public static func remaining(until targetDate: Date, from now: Date) -> String {
        let parts = parts(until: targetDate, from: now)
        guard !parts.isReached else { return "00:00:00" }
        return format(days: parts.days, hours: parts.hours, minutes: parts.minutes, seconds: parts.seconds)
    }

    /// Compact form for list rows. Days hide the seconds to keep the trailing column narrow.
    public static func remainingShort(until targetDate: Date, from now: Date) -> String {
        let parts = parts(until: targetDate, from: now)
        guard !parts.isReached else { return "00:00" }
        if parts.days > 0 {
            return String(format: "%d天 %02d:%02d", parts.days, parts.hours, parts.minutes)
        }
        return String(format: "%02d:%02d:%02d", parts.hours, parts.minutes, parts.seconds)
    }

    /// How long ago a reached target was.
    public static func elapsed(since targetDate: Date, now: Date) -> String {
        let total = max(0, Int(floor(now.timeIntervalSince(targetDate))))
        let days = total / 86_400
        let hours = (total % 86_400) / 3_600
        let minutes = (total % 3_600) / 60
        let seconds = total % 60
        return format(days: days, hours: hours, minutes: minutes, seconds: seconds)
    }

    public static func elapsedShort(since targetDate: Date, now: Date) -> String {
        let total = max(0, Int(floor(now.timeIntervalSince(targetDate))))
        let days = total / 86_400
        let hours = (total % 86_400) / 3_600
        let minutes = (total % 3_600) / 60
        let seconds = total % 60
        if days > 0 {
            return String(format: "%d天 %02d:%02d", days, hours, minutes)
        }
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }

    /// Progress from the moment the countdown was created until its target, clamped to 0...1.
    public static func progress(createdAt: Date, targetDate: Date, now: Date) -> Double {
        let total = targetDate.timeIntervalSince(createdAt)
        guard total > 0 else {
            return now >= targetDate ? 1 : 0
        }
        let elapsed = now.timeIntervalSince(createdAt)
        return min(max(elapsed / total, 0), 1)
    }

    private static func format(days: Int, hours: Int, minutes: Int, seconds: Int) -> String {
        if days > 0 {
            return String(format: "%d天 %02d:%02d:%02d", days, hours, minutes, seconds)
        }
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
}
