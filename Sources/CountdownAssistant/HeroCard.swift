import SwiftUI
import CountdownCore

struct HeroCard: View {
    let event: CountdownEvent
    let now: Date

    var body: some View {
        let parts = CountdownMath.parts(until: event.targetDate, from: now)
        let progress = CountdownMath.progress(createdAt: event.createdAt, targetDate: event.targetDate, now: now)
        VStack(alignment: .leading, spacing: 13) {
            header(parts: parts)
            if parts.isReached {
                reachedBody
            } else {
                countdownGrid(parts)
            }
            progressSection(progress: progress, isReached: parts.isReached)
        }
        .foregroundStyle(.white)
        .padding(17)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.42), Color.white.opacity(0.04)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .compositingGroup()
        .shadow(color: Theme.violet.opacity(0.28), radius: 16, x: 0, y: 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText(parts: parts))
    }

    private func header(parts: CountdownParts) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Text(event.emoji)
                .font(.system(size: 19))
                .frame(width: 38, height: 38)
                .background(Color.white.opacity(0.16), in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .lineLimit(1)
                Text(DateDisplay.target(event.targetDate, relativeTo: now))
                    .font(.system(size: 10.5, weight: .medium))
                    .opacity(0.80)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            HStack(spacing: 4) {
                Circle()
                    .fill(parts.isReached ? Color.white.opacity(0.72) : Color(red: 0.72, green: 1.0, blue: 0.78))
                    .frame(width: 5, height: 5)
                Text(parts.isReached ? "已结束" : "进行中")
                    .font(.system(size: 10, weight: .semibold))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.white.opacity(0.15), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
        }
    }

    private func countdownGrid(_ parts: CountdownParts) -> some View {
        HStack(spacing: 3) {
            digitCell(value: parts.days, label: "天", digits: max(2, String(parts.days).count))
            colon
            digitCell(value: parts.hours, label: "时", digits: 2)
            colon
            digitCell(value: parts.minutes, label: "分", digits: 2)
            colon
            digitCell(value: parts.seconds, label: "秒", digits: 2)
        }
    }

    private func digitCell(value: Int, label: String, digits: Int) -> some View {
        VStack(spacing: 2) {
            Text(String(format: "%0\(digits)d", value))
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.65)
                .lineLimit(1)
            Text(label)
                .font(.system(size: 9.5, weight: .semibold))
                .opacity(0.72)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(Color.white.opacity(0.14))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
        )
    }

    private var colon: some View {
        Text(":")
            .font(.system(size: 22, weight: .bold, design: .rounded))
            .opacity(0.4)
            .padding(.bottom, 15)
    }

    private var reachedBody: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 27, weight: .semibold))
            VStack(alignment: .leading, spacing: 2) {
                Text("已到达")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                Text(reachedSubtitle)
                    .font(.system(size: 11, weight: .medium))
                    .opacity(0.82)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.12))
        )
    }

    private var reachedSubtitle: String {
        let elapsed = now.timeIntervalSince(event.targetDate)
        if elapsed < 60 {
            return "约定的一刻刚刚到来"
        }
        return "已过去 \(CountdownMath.elapsedShort(since: event.targetDate, now: now))"
    }

    private func progressSection(progress: Double, isReached: Bool) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.18))
                    Capsule()
                        .fill(Color.white.opacity(0.92))
                        .frame(width: max(6, proxy.size.width * progress))
                }
            }
            .frame(height: 5)

            HStack(spacing: 10) {
                Text(isReached ? "时间进度 100%" : "时间进度 \(Int((progress * 100).rounded()))%")
                Spacer(minLength: 0)
                if !event.note.isEmpty {
                    Text(event.note)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            .font(.system(size: 10, weight: .medium))
            .opacity(0.80)
        }
    }

    private var cardBackground: some View {
        ZStack {
            Theme.heroGradient
            Circle()
                .fill(Color.white.opacity(0.14))
                .frame(width: 190, height: 190)
                .blur(radius: 8)
                .offset(x: 128, y: -112)
            Circle()
                .fill(Color.black.opacity(0.10))
                .frame(width: 160, height: 160)
                .blur(radius: 14)
                .offset(x: -142, y: 124)
        }
    }

    private func accessibilityText(parts: CountdownParts) -> String {
        if parts.isReached {
            return "\(event.title)，已到达"
        }
        return "\(event.title)，还有 \(parts.days) 天 \(parts.hours) 小时 \(parts.minutes) 分 \(parts.seconds) 秒"
    }
}
