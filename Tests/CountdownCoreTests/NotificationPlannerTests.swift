import XCTest
@testable import CountdownCore

final class NotificationPlannerTests: XCTestCase {
    private let base = Date(timeIntervalSince1970: 1_700_000_000)

    private func event(
        targetOffset: TimeInterval,
        offsets: [Int],
        note: String = "",
        id: UUID = UUID(),
        emoji: String = "🎂",
        title: String = "生日"
    ) -> CountdownEvent {
        CountdownEvent(
            id: id,
            title: title,
            targetDate: base.addingTimeInterval(targetOffset),
            note: note,
            emoji: emoji,
            reminderOffsets: offsets,
            createdAt: base.addingTimeInterval(-3_600)
        )
    }

    func testPlanSkipsRemindersWhoseFireDateHasPassed() {
        // Target is two hours after `now`: the one-day reminder is already in the past,
        // while the one-hour, ten-minute and at-target reminders are still ahead.
        let item = event(targetOffset: 7_200, offsets: [0, 10, 60, 1440], note: "记得订蛋糕")
        let plans = NotificationPlanner.plan(events: [item], now: base)

        XCTAssertEqual(plans.map(\.fireDate), [
            base.addingTimeInterval(3_600),
            base.addingTimeInterval(6_600),
            base.addingTimeInterval(7_200)
        ])
        XCTAssertEqual(plans.map(\.identifier), [
            NotificationPlanner.identifier(for: item.id, offsetMinutes: 60),
            NotificationPlanner.identifier(for: item.id, offsetMinutes: 10),
            NotificationPlanner.identifier(for: item.id, offsetMinutes: 0)
        ])
        for plan in plans {
            XCTAssertTrue(plan.identifier.hasPrefix(NotificationPlanner.identifierPrefix))
            XCTAssertTrue(plan.identifier.contains(item.id.uuidString))
        }
    }

    func testPlanUsesChineseCopy() {
        let item = event(targetOffset: 7_200, offsets: [0, 10, 60], note: "记得订蛋糕")
        let plans = NotificationPlanner.plan(events: [item], now: base)
        XCTAssertEqual(plans.count, 3)

        let oneHour = plans[0]
        XCTAssertEqual(oneHour.title, "🎂 生日 即将到来")
        XCTAssertTrue(oneHour.body.contains("还有 1 小时"))
        XCTAssertTrue(oneHour.body.contains("记得订蛋糕"))

        let tenMinutes = plans[1]
        XCTAssertTrue(tenMinutes.body.contains("还有 10 分钟"))

        let atTarget = plans[2]
        XCTAssertEqual(atTarget.title, "🎂 生日 到时间了")
        XCTAssertTrue(atTarget.body.contains("约定的时刻已经到来"))
        XCTAssertTrue(atTarget.body.contains("记得订蛋糕"))
    }

    func testPlanOmitsEmptyNoteFromBody() {
        let item = event(targetOffset: 3_600, offsets: [0])
        let plans = NotificationPlanner.plan(events: [item], now: base)
        XCTAssertEqual(plans.count, 1)
        XCTAssertFalse(plans[0].body.contains("\n"))
        XCTAssertEqual(plans[0].body, "约定的时刻已经到来，去看看它吧。")
    }

    func testPlanExcludesExactNowAndPastEvents() {
        XCTAssertTrue(NotificationPlanner.plan(events: [event(targetOffset: 0, offsets: [0])], now: base).isEmpty)
        XCTAssertTrue(NotificationPlanner.plan(events: [event(targetOffset: -60, offsets: [0, 10, 60])], now: base).isEmpty)

        // Target in 30 minutes: only the 10-minute and at-target reminders remain.
        let item = event(targetOffset: 1_800, offsets: [0, 10, 60])
        let plans = NotificationPlanner.plan(events: [item], now: base)
        XCTAssertEqual(plans.map(\.fireDate), [base.addingTimeInterval(1_200), base.addingTimeInterval(1_800)])
    }

    func testPlanFiltersNegativeOffsetsAndDeduplicates() {
        let item = event(targetOffset: 3_600, offsets: [10, 10, -5, 0, 0])
        let plans = NotificationPlanner.plan(events: [item], now: base)
        XCTAssertEqual(plans.count, 2)
        XCTAssertEqual(Set(plans.map(\.identifier)).count, 2)
        XCTAssertFalse(plans.contains { $0.identifier.hasSuffix(".-5") })
    }

    func testPlanSortsAcrossEventsByFireDate() {
        let later = event(targetOffset: 7_200, offsets: [0], id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!, title: "第二")
        let earlier = event(targetOffset: 3_600, offsets: [0], id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!, title: "第一")
        let plans = NotificationPlanner.plan(events: [later, earlier], now: base)
        XCTAssertEqual(plans.map(\.fireDate), [base.addingTimeInterval(3_600), base.addingTimeInterval(7_200)])
        XCTAssertEqual(plans.map(\.title), ["🎂 第一 到时间了", "🎂 第二 到时间了"])
    }
}
