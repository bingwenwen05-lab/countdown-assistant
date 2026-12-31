import SwiftUI
import CountdownCore

struct DashboardView: View {
    let events: [CountdownEvent]
    @Binding var selectedID: UUID?
    let onNew: () -> Void
    let onEdit: (CountdownEvent) -> Void
    let onDelete: (CountdownEvent) -> Void
    let onQuit: () -> Void
    let onOpenDataFolder: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let now = context.date
                ScrollView {
                    VStack(spacing: 14) {
                        if events.isEmpty {
                            EmptyStateView(onNew: onNew)
                                .padding(.top, 18)
                        } else {
                            heroSection(now: now)
                            listSection(now: now)
                        }
                    }
                    .padding(.horizontal, Theme.horizontalPadding)
                    .padding(.top, 4)
                    .padding(.bottom, 22)
                    .frame(maxWidth: .infinity, alignment: .top)
                }
                .scrollIndicators(.hidden)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(width: Theme.popoverWidth, height: Theme.popoverHeight, alignment: .top)
    }

    private var header: some View {
        HStack(spacing: 10) {
            AppIconBadge(size: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text("倒计时小助手")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Text("把期待，数成每一天")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Button(action: onNew) {
                Label("新建", systemImage: "plus")
            }
            .buttonStyle(BrandButtonStyle(horizontalPadding: 11, verticalPadding: 6, fontSize: 12))
            .help("新建倒计时")
            .accessibilityLabel("新建倒计时")

            Menu {
                Button("打开数据文件夹", action: onOpenDataFolder)
                Divider()
                Button("退出倒计时小助手", action: onQuit)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
                    .contentShape(Circle())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("更多操作")
            .accessibilityLabel("更多操作")
        }
        .padding(.horizontal, Theme.horizontalPadding)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }

    private func featuredEvent(now: Date) -> CountdownEvent? {
        if let selectedID, let selected = events.first(where: { $0.id == selectedID }) {
            return selected
        }
        return CountdownOrdering.nextEvent(in: events, now: now)
            ?? CountdownOrdering.ended(events, now: now).first
    }

    @ViewBuilder
    private func heroSection(now: Date) -> some View {
        if let event = featuredEvent(now: now) {
            HeroCard(event: event, now: now)
        }
    }

    private func listSection(now: Date) -> some View {
        let upcoming = CountdownOrdering.upcoming(events, now: now)
        let ended = CountdownOrdering.ended(events, now: now)
        let featuredID = featuredEvent(now: now)?.id

        return VStack(alignment: .leading, spacing: 8) {
            if !upcoming.isEmpty {
                sectionHeader(title: "即将到来", count: upcoming.count, icon: "sparkles")
                VStack(spacing: 4) {
                    ForEach(upcoming) { event in
                        row(event: event, now: now, isEnded: false, featuredID: featuredID)
                    }
                }
            }

            if !ended.isEmpty {
                sectionHeader(title: "已结束", count: ended.count, icon: "checkmark.seal")
                    .padding(.top, upcoming.isEmpty ? 0 : 6)
                VStack(spacing: 4) {
                    ForEach(ended) { event in
                        row(event: event, now: now, isEnded: true, featuredID: featuredID)
                    }
                }
            }
        }
    }

    private func row(
        event: CountdownEvent,
        now: Date,
        isEnded: Bool,
        featuredID: UUID?
    ) -> some View {
        CountdownRow(
            event: event,
            now: now,
            isSelected: featuredID == event.id,
            isEnded: isEnded,
            onSelect: {
                withAnimation(.easeInOut(duration: 0.16)) {
                    selectedID = event.id
                }
            },
            onEdit: { onEdit(event) },
            onDelete: { onDelete(event) }
        )
    }

    private func sectionHeader(title: String, count: Int, icon: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Theme.violet)
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
            Text("\(count)")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 6)
                .padding(.vertical, 1.5)
                .background(Color.primary.opacity(0.06), in: Capsule())
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 2)
    }
}

struct EmptyStateView: View {
    let onNew: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle()
                    .fill(Theme.brandGradient)
                    .frame(width: 84, height: 84)
                    .opacity(0.16)
                Circle()
                    .fill(Theme.brandGradient)
                    .frame(width: 64, height: 64)
                Image(systemName: "hourglass")
                    .font(.system(size: 27, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .shadow(color: Theme.violet.opacity(0.25), radius: 14, x: 0, y: 8)

            Text("还没有倒计时")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .padding(.top, 18)

            Text("把期待的事情记下来，\n让每一次等待都有回响。")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.top, 8)

            Button(action: onNew) {
                Label("新建第一个倒计时", systemImage: "plus")
            }
            .buttonStyle(BrandButtonStyle(horizontalPadding: 18, verticalPadding: 9, fontSize: 12.5))
            .padding(.top, 20)

            VStack(spacing: 6) {
                hintRow(icon: "bell.fill", text: "到点或提前收到系统通知")
                hintRow(icon: "clock", text: "菜单栏实时显示下一个倒计时")
                hintRow(icon: "lock.fill", text: "数据只保存在这台 Mac 上")
            }
            .padding(.top, 24)
            .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity)
    }

    private func hintRow(icon: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.violet)
                .frame(width: 18)
            Text(text)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
