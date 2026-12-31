import AppKit
import SwiftUI

enum Theme {
    static let popoverWidth: CGFloat = 392
    static let popoverHeight: CGFloat = 584
    static let horizontalPadding: CGFloat = 18

    static let coral = Color(red: 1.00, green: 0.47, blue: 0.32)
    static let amber = Color(red: 1.00, green: 0.70, blue: 0.34)
    static let violet = Color(red: 0.45, green: 0.36, blue: 0.93)
    static let accentSoft = Color(red: 0.45, green: 0.36, blue: 0.93).opacity(0.12)

    static let heroGradient = LinearGradient(
        colors: [
            Color(red: 1.00, green: 0.48, blue: 0.32),
            Color(red: 0.91, green: 0.33, blue: 0.52),
            Color(red: 0.42, green: 0.34, blue: 0.90)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let brandGradient = LinearGradient(
        colors: [
            Color(red: 0.99, green: 0.43, blue: 0.34),
            Color(red: 0.45, green: 0.35, blue: 0.92)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )
}

struct PopoverBackground: View {
    var body: some View {
        ZStack {
            Color(nsColor: .windowBackgroundColor)
            RadialGradient(
                colors: [Theme.coral.opacity(0.16), Color.clear],
                center: .topLeading,
                startRadius: 10,
                endRadius: 340
            )
            RadialGradient(
                colors: [Theme.violet.opacity(0.13), Color.clear],
                center: .bottomTrailing,
                startRadius: 10,
                endRadius: 380
            )
        }
        .ignoresSafeArea()
    }
}

enum DateDisplay {
    private static let sameYearFormatter = makeFormatter("M月d日 EEE HH:mm")
    private static let otherYearFormatter = makeFormatter("yyyy年M月d日 EEE HH:mm")

    /// e.g. "12月31日 周四 23:59", including the year when the target is in another year.
    static func target(_ date: Date, relativeTo now: Date = Date()) -> String {
        let calendar = Calendar.current
        let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: now)
        return (sameYear ? sameYearFormatter : otherYearFormatter).string(from: date)
    }

    private static func makeFormatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.dateFormat = format
        return formatter
    }
}
