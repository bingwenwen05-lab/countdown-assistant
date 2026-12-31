import Foundation

/// A single countdown that the user is looking forward to.
public struct CountdownEvent: Codable, Identifiable, Equatable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var targetDate: Date
    public var note: String
    public var emoji: String
    /// Minutes before `targetDate` to fire a reminder. `0` means at the target time.
    public var reminderOffsets: [Int]
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        targetDate: Date,
        note: String = "",
        emoji: String = CountdownValidator.defaultEmoji,
        reminderOffsets: [Int] = [0],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.targetDate = targetDate
        self.note = note
        self.emoji = emoji
        self.reminderOffsets = reminderOffsets
        self.createdAt = createdAt
    }
}

/// The editable fields of a countdown, before validation.
public struct CountdownDraft: Equatable, Sendable {
    public var title: String
    public var targetDate: Date
    public var note: String
    public var emoji: String
    public var reminderOffsets: [Int]

    public init(
        title: String,
        targetDate: Date,
        note: String = "",
        emoji: String = CountdownValidator.defaultEmoji,
        reminderOffsets: [Int] = [0]
    ) {
        self.title = title
        self.targetDate = targetDate
        self.note = note
        self.emoji = emoji
        self.reminderOffsets = reminderOffsets
    }
}

public enum CountdownValidationError: Error, LocalizedError, Equatable {
    case emptyTitle
    case titleTooLong(max: Int)
    case targetNotInFuture
    case noteTooLong(max: Int)

    public var errorDescription: String? {
        switch self {
        case .emptyTitle:
            return "给倒计时起个名字吧。"
        case .titleTooLong(let max):
            return "名称最多 \(max) 个字符。"
        case .targetNotInFuture:
            return "目标时间需要晚于现在。"
        case .noteTooLong(let max):
            return "备注最多 \(max) 个字符。"
        }
    }
}

public enum CountdownValidator {
    public static let maxTitleLength = 40
    public static let maxNoteLength = 200
    public static let defaultEmoji = "🎉"
    public static let emojiPresets = ["🎉", "🎂", "✈️", "📚", "💼", "❤️", "🎯", "⏰"]
    /// Reminder choices offered in the editor, in minutes before the target.
    public static let reminderPresets = [0, 10, 60, 1440]

    public static func normalize(_ draft: CountdownDraft) -> CountdownDraft {
        var normalized = draft
        normalized.title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        normalized.note = draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        let emoji = draft.emoji.trimmingCharacters(in: .whitespacesAndNewlines)
        normalized.emoji = emoji.isEmpty ? defaultEmoji : emoji
        normalized.reminderOffsets = Array(Set(draft.reminderOffsets.filter { $0 >= 0 })).sorted()
        return normalized
    }

    public static func validate(_ draft: CountdownDraft, now: Date = Date()) throws -> CountdownDraft {
        let normalized = normalize(draft)
        guard !normalized.title.isEmpty else {
            throw CountdownValidationError.emptyTitle
        }
        guard normalized.title.count <= maxTitleLength else {
            throw CountdownValidationError.titleTooLong(max: maxTitleLength)
        }
        guard normalized.note.count <= maxNoteLength else {
            throw CountdownValidationError.noteTooLong(max: maxNoteLength)
        }
        guard normalized.targetDate > now else {
            throw CountdownValidationError.targetNotInFuture
        }
        return normalized
    }
}

/// Chinese labels for reminder offsets.
public enum ReminderFormatter {
    public static func label(minutesBefore offset: Int) -> String {
        switch offset {
        case 0:
            return "到点时"
        case 1..<60:
            return "提前 \(offset) 分钟"
        case 60..<1440 where offset % 60 == 0:
            return "提前 \(offset / 60) 小时"
        case 1440... where offset % 1440 == 0:
            return "提前 \(offset / 1440) 天"
        default:
            return "提前 \(offset) 分钟"
        }
    }

    public static func countdownPhrase(minutesBefore offset: Int) -> String {
        if offset == 0 {
            return "到时间了"
        }
        if offset >= 1440 && offset % 1440 == 0 {
            return "还有 \(offset / 1440) 天"
        }
        if offset >= 60 && offset % 60 == 0 {
            return "还有 \(offset / 60) 小时"
        }
        return "还有 \(offset) 分钟"
    }
}
