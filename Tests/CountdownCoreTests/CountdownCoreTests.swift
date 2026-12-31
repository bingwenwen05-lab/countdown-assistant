import XCTest
@testable import CountdownCore

/// 2 days, 3 hours, 4 minutes and 5 seconds, written as a literal so the Swift
/// type checker does not have to solve a long arithmetic expression.
private let twoDaysThreeHoursFourMinutesFiveSeconds: TimeInterval = 183_845

final class CountdownMathTests: XCTestCase {
    private let base = Date(timeIntervalSince1970: 1_700_000_000)

    func testPartsSplitExactDuration() {
        let target = base.addingTimeInterval(twoDaysThreeHoursFourMinutesFiveSeconds)
        let parts = CountdownMath.parts(until: target, from: base)
        XCTAssertFalse(parts.isReached)
        XCTAssertEqual(parts.days, 2)
        XCTAssertEqual(parts.hours, 3)
        XCTAssertEqual(parts.minutes, 4)
        XCTAssertEqual(parts.seconds, 5)
        XCTAssertEqual(parts.totalSeconds, 183_845)
    }

    func testPartialSecondRoundsUpSoCountdownNeverShowsZeroEarly() {
        let parts = CountdownMath.parts(until: base.addingTimeInterval(0.2), from: base)
        XCTAssertEqual(parts.totalSeconds, 1)
        XCTAssertEqual(parts.seconds, 1)
        XCTAssertFalse(parts.isReached)
        XCTAssertEqual(CountdownMath.remaining(until: base.addingTimeInterval(0.2), from: base), "00:00:01")
    }

    func testReachedAtExactTargetAndAfter() {
        let atTarget = CountdownMath.parts(until: base, from: base)
        XCTAssertTrue(atTarget.isReached)
        XCTAssertEqual(atTarget.totalSeconds, 0)
        XCTAssertEqual(CountdownMath.remaining(until: base, from: base), "00:00:00")

        let after = CountdownMath.parts(until: base, from: base.addingTimeInterval(5))
        XCTAssertTrue(after.isReached)
        XCTAssertEqual(after.totalSeconds, 0)
    }

    func testRemainingReadableStrings() {
        let withDays = base.addingTimeInterval(twoDaysThreeHoursFourMinutesFiveSeconds)
        XCTAssertEqual(CountdownMath.remaining(until: withDays, from: base), "2天 03:04:05")
        XCTAssertEqual(CountdownMath.remainingShort(until: withDays, from: base), "2天 03:04")

        let underOneDay = base.addingTimeInterval(11_045)
        XCTAssertEqual(CountdownMath.remaining(until: underOneDay, from: base), "03:04:05")
        XCTAssertEqual(CountdownMath.remainingShort(until: underOneDay, from: base), "03:04:05")

        let manyDays = base.addingTimeInterval(34_560_000)
        XCTAssertEqual(CountdownMath.remaining(until: manyDays, from: base), "400天 00:00:00")
    }

    func testElapsedStrings() {
        let target = base.addingTimeInterval(-twoDaysThreeHoursFourMinutesFiveSeconds)
        XCTAssertEqual(CountdownMath.elapsed(since: target, now: base), "2天 03:04:05")
        XCTAssertEqual(CountdownMath.elapsedShort(since: target, now: base), "2天 03:04")

        let recently = base.addingTimeInterval(-65)
        XCTAssertEqual(CountdownMath.elapsed(since: recently, now: base), "00:01:05")
        XCTAssertEqual(CountdownMath.elapsedShort(since: recently, now: base), "00:01:05")

        // Future targets clamp to zero rather than returning negative elapsed time.
        XCTAssertEqual(CountdownMath.elapsed(since: base.addingTimeInterval(100), now: base), "00:00:00")
    }

    func testProgressIsClamped() {
        let target = base.addingTimeInterval(100)
        XCTAssertEqual(CountdownMath.progress(createdAt: base, targetDate: target, now: base.addingTimeInterval(25)), 0.25, accuracy: 0.000_001)
        XCTAssertEqual(CountdownMath.progress(createdAt: base, targetDate: target, now: base.addingTimeInterval(-10)), 0, accuracy: 0.000_001)
        XCTAssertEqual(CountdownMath.progress(createdAt: base, targetDate: target, now: base.addingTimeInterval(200)), 1, accuracy: 0.000_001)
        XCTAssertEqual(CountdownMath.progress(createdAt: base, targetDate: base, now: base.addingTimeInterval(1)), 1, accuracy: 0.000_001)
    }
}

final class CountdownValidatorTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    func testNormalizeTrimsAndDedupesReminders() {
        let draft = CountdownDraft(
            title: "  生日  ",
            targetDate: now.addingTimeInterval(3_600),
            note: "  买蛋糕  ",
            emoji: "  ",
            reminderOffsets: [60, 0, -5, 10, 10, 0]
        )
        let normalized = CountdownValidator.normalize(draft)
        XCTAssertEqual(normalized.title, "生日")
        XCTAssertEqual(normalized.note, "买蛋糕")
        XCTAssertEqual(normalized.emoji, CountdownValidator.defaultEmoji)
        XCTAssertEqual(normalized.reminderOffsets, [0, 10, 60])
        XCTAssertEqual(normalized.targetDate, draft.targetDate)
    }

    func testValidateAcceptsBoundaryLengthsAndFutureTarget() throws {
        let title = String(repeating: "字", count: CountdownValidator.maxTitleLength)
        let note = String(repeating: "注", count: CountdownValidator.maxNoteLength)
        let draft = CountdownDraft(title: title, targetDate: now.addingTimeInterval(1), note: note, emoji: "🎯", reminderOffsets: [0])
        let validated = try CountdownValidator.validate(draft, now: now)
        XCTAssertEqual(validated.title, title)
        XCTAssertEqual(validated.note, note)
    }

    func testEmptyTitleIsRejected() {
        let draft = CountdownDraft(title: "   \n", targetDate: now.addingTimeInterval(60))
        XCTAssertThrowsError(try CountdownValidator.validate(draft, now: now)) { error in
            XCTAssertEqual(error as? CountdownValidationError, .emptyTitle)
            XCTAssertEqual(error.localizedDescription, "给倒计时起个名字吧。")
        }
    }

    func testOverlongTitleAndNoteAreRejected() {
        let longTitle = CountdownDraft(
            title: String(repeating: "字", count: CountdownValidator.maxTitleLength + 1),
            targetDate: now.addingTimeInterval(60)
        )
        XCTAssertThrowsError(try CountdownValidator.validate(longTitle, now: now)) { error in
            XCTAssertEqual(error as? CountdownValidationError, .titleTooLong(max: CountdownValidator.maxTitleLength))
        }

        let longNote = CountdownDraft(
            title: "标题",
            targetDate: now.addingTimeInterval(60),
            note: String(repeating: "注", count: CountdownValidator.maxNoteLength + 1)
        )
        XCTAssertThrowsError(try CountdownValidator.validate(longNote, now: now)) { error in
            XCTAssertEqual(error as? CountdownValidationError, .noteTooLong(max: CountdownValidator.maxNoteLength))
        }
    }

    func testTargetMustBeStrictlyInTheFuture() {
        let atNow = CountdownDraft(title: "现在", targetDate: now)
        XCTAssertThrowsError(try CountdownValidator.validate(atNow, now: now)) { error in
            XCTAssertEqual(error as? CountdownValidationError, .targetNotInFuture)
        }
        let inPast = CountdownDraft(title: "过去", targetDate: now.addingTimeInterval(-1))
        XCTAssertThrowsError(try CountdownValidator.validate(inPast, now: now)) { error in
            XCTAssertEqual(error as? CountdownValidationError, .targetNotInFuture)
        }
    }

    func testReminderLabels() {
        XCTAssertEqual(ReminderFormatter.label(minutesBefore: 0), "到点时")
        XCTAssertEqual(ReminderFormatter.label(minutesBefore: 5), "提前 5 分钟")
        XCTAssertEqual(ReminderFormatter.label(minutesBefore: 60), "提前 1 小时")
        XCTAssertEqual(ReminderFormatter.label(minutesBefore: 120), "提前 2 小时")
        XCTAssertEqual(ReminderFormatter.label(minutesBefore: 1440), "提前 1 天")
        XCTAssertEqual(ReminderFormatter.label(minutesBefore: 10_080), "提前 7 天")
        XCTAssertEqual(ReminderFormatter.label(minutesBefore: 90), "提前 90 分钟")
        XCTAssertEqual(ReminderFormatter.label(minutesBefore: 1500), "提前 1500 分钟")
    }

    func testReminderPhrases() {
        XCTAssertEqual(ReminderFormatter.countdownPhrase(minutesBefore: 0), "到时间了")
        XCTAssertEqual(ReminderFormatter.countdownPhrase(minutesBefore: 10), "还有 10 分钟")
        XCTAssertEqual(ReminderFormatter.countdownPhrase(minutesBefore: 60), "还有 1 小时")
        XCTAssertEqual(ReminderFormatter.countdownPhrase(minutesBefore: 1440), "还有 1 天")
        XCTAssertEqual(ReminderFormatter.countdownPhrase(minutesBefore: 90), "还有 90 分钟")
    }
}

final class CountdownOrderingAndMenuBarTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    private func event(
        _ title: String,
        offset: TimeInterval,
        createdAt: TimeInterval = 0,
        id: UUID = UUID(),
        emoji: String = "🎯"
    ) -> CountdownEvent {
        CountdownEvent(
            id: id,
            title: title,
            targetDate: now.addingTimeInterval(offset),
            note: "",
            emoji: emoji,
            reminderOffsets: [],
            createdAt: now.addingTimeInterval(-1_000 + createdAt)
        )
    }

    func testUpcomingEndedAndNextEvent() {
        let past = event("过去", offset: -60)
        let exactNow = event("此刻", offset: 0)
        let soon = event("最近", offset: 60)
        let later = event("稍后", offset: 120)
        let events = [later, past, soon, exactNow]

        let upcoming = CountdownOrdering.upcoming(events, now: now)
        XCTAssertEqual(upcoming.map(\.title), ["最近", "稍后"])

        let ended = CountdownOrdering.ended(events, now: now)
        XCTAssertEqual(ended.map(\.title), ["此刻", "过去"])

        XCTAssertEqual(CountdownOrdering.nextEvent(in: events, now: now)?.title, "最近")
        XCTAssertEqual(CountdownOrdering.sortedForDisplay(events, now: now).map(\.title), ["最近", "稍后", "此刻", "过去"])
    }

    func testOrderingTieBreakersAreDeterministic() {
        let idLow = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let idHigh = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
        let sameTarget = [event("B", offset: 60, id: idHigh), event("A", offset: 60, id: idLow)]
        XCTAssertEqual(CountdownOrdering.upcoming(sameTarget, now: now).map(\.title), ["A", "B"])

        let sameEverythingExceptCreation = [
            event("较新", offset: 60, createdAt: 20, id: idHigh),
            event("较早", offset: 60, createdAt: 10, id: idLow)
        ]
        XCTAssertEqual(CountdownOrdering.upcoming(sameEverythingExceptCreation, now: now).map(\.title), ["较早", "较新"])
    }

    func testMenuBarSummaries() {
        let empty = CountdownMenuBar.summary(events: [], now: now)
        XCTAssertEqual(empty.title, "添加倒计时")
        XCTAssertTrue(empty.tooltip.contains("第一个倒计时"))

        let ended = CountdownMenuBar.summary(events: [event("过去", offset: -1)], now: now)
        XCTAssertEqual(ended.title, "已结束")

        let next = event(
            "这是一个非常长的倒计时名称",
            offset: twoDaysThreeHoursFourMinutesFiveSeconds,
            emoji: "🎂"
        )
        let summary = CountdownMenuBar.summary(events: [event("更晚", offset: 900_000), next], now: now)
        XCTAssertEqual(summary.title, "这是一个非… 2天 03:04:05")
        XCTAssertEqual(summary.title.components(separatedBy: " ").first?.count, 6)
        XCTAssertTrue(summary.tooltip.contains("这是一个非常长的倒计时名称"))
        XCTAssertTrue(summary.tooltip.contains("2天 03:04:05"))
        XCTAssertTrue(summary.accessibilityLabel.contains("这是一个非常长的倒计时名称"))
        XCTAssertTrue(summary.accessibilityLabel.contains("2天 03:04:05"))
    }

    func testNameTruncation() {
        XCTAssertEqual(CountdownMenuBar.truncated("生日", maxLength: 6), "生日")
        XCTAssertEqual(CountdownMenuBar.truncated("一二三四五六", maxLength: 6), "一二三四五六")
        XCTAssertEqual(CountdownMenuBar.truncated("一二三四五六七", maxLength: 6), "一二三四五…")
        XCTAssertEqual(CountdownMenuBar.truncated("  生日  ", maxLength: 6), "生日")
        XCTAssertEqual(CountdownMenuBar.truncated("一二三", maxLength: 1), "一")
        XCTAssertEqual(CountdownMenuBar.truncated("一二三", maxLength: 0), "")
    }
}
