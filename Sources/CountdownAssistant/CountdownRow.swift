import SwiftUI
import CountdownCore

struct CountdownRow: View {
    let event: CountdownEvent
    let now: Date
    let isSelected: Bool
    let isEnded: Bool
    let onSelect: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @State private var hovering = false

    var body: some View {
        HStack(spacing: 10) {
            Text(event.emoji)
                .font(.system(size: 16))
                .frame(width: 34, height: 34)
                .background(Color.primary.opacity(0.055), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .foregroundStyle(isEnded ? Color.secondary : Color.primary)
                HStack(spacing: 4) {
                    Text(DateDisplay.target(event.targetDate, relativeTo: now))
                        .lineLimit(1)
                    if !event.reminderOffsets.isEmpty {
                        Image(systemName: "bell.fill")
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(isEnded ? Color.secondary : Theme.violet)
                            .help("已设置提醒")
                    }
                }
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(.secondary)
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 2) {
                Text(isEnded ? "已过" : "还有")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.tertiary)
                Text(trailingTime)
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(isEnded ? Color.secondary : (isSelected ? Theme.violet : Color.primary))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .fixedSize(horizontal: true, vertical: false)

            Menu {
                Button("编辑", action: onEdit)
                Divider()
                Button("删除", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 26)
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("编辑或删除")
            .accessibilityLabel("\(event.title) 的更多操作")
        }
        .padding(.leading, 8)
        .padding(.trailing, 4)
        .padding(.vertical, 7)
        .background(rowBackground)
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onTapGesture(perform: onSelect)
        .onHover { hovering = $0 }
        .contextMenu {
            Button("编辑", action: onEdit)
            Button("删除", role: .destructive, action: onDelete)
        }
    }

    private var trailingTime: String {
        if isEnded {
            return CountdownMath.elapsedShort(since: event.targetDate, now: now)
        }
        return CountdownMath.remainingShort(until: event.targetDate, from: now)
    }

    private var rowBackground: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(isSelected ? Theme.accentSoft : (hovering ? Color.primary.opacity(0.055) : Color.clear))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(isSelected ? Theme.violet.opacity(0.22) : Color.clear, lineWidth: 1)
            )
    }
}
