import SwiftUI
import CountdownCore

struct EditorView: View {
    let event: CountdownEvent?
    let notificationManager: NotificationManager
    let onCancel: () -> Void
    let onSave: (CountdownDraft) throws -> Void
    let onReminderDenied: () -> Void

    @State private var title: String
    @State private var note: String
    @State private var emoji: String
    @State private var targetDate: Date
    @State private var reminderOffsets: Set<Int>
    @State private var errorMessage: String?
    @State private var isSaving = false
    @FocusState private var titleFocused: Bool

    init(
        event: CountdownEvent?,
        notificationManager: NotificationManager,
        onCancel: @escaping () -> Void,
        onSave: @escaping (CountdownDraft) throws -> Void,
        onReminderDenied: @escaping () -> Void
    ) {
        self.event = event
        self.notificationManager = notificationManager
        self.onCancel = onCancel
        self.onSave = onSave
        self.onReminderDenied = onReminderDenied
        _title = State(initialValue: event?.title ?? "")
        _note = State(initialValue: event?.note ?? "")
        _emoji = State(initialValue: event?.emoji ?? CountdownValidator.defaultEmoji)
        _targetDate = State(initialValue: event?.targetDate ?? EditorView.defaultTargetDate())
        _reminderOffsets = State(initialValue: Set(event?.reminderOffsets ?? [0]))
    }

    private static func defaultTargetDate() -> Date {
        let calendar = Calendar.current
        let base = Date().addingTimeInterval(3_600)
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: base)
        return calendar.date(from: components) ?? base
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    titleField
                    emojiField
                    dateField
                    noteField
                    reminderField

                    if let errorMessage {
                        Label(errorMessage, systemImage: "exclamationmark.circle.fill")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                            .transition(.opacity)
                    }
                }
                .padding(.horizontal, Theme.horizontalPadding)
                .padding(.top, 4)
                .padding(.bottom, 14)
            }
            .scrollIndicators(.hidden)
            footer
        }
        .frame(width: Theme.popoverWidth, height: Theme.popoverHeight, alignment: .top)
        .onAppear {
            guard event == nil else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                titleFocused = true
            }
        }
        .onChange(of: title) { _, _ in errorMessage = nil }
        .onChange(of: targetDate) { _, _ in errorMessage = nil }
        .onChange(of: note) { _, _ in errorMessage = nil }
        .onChange(of: reminderOffsets) { _, _ in errorMessage = nil }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 10) {
            Button(action: onCancel) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 12, weight: .bold))
                    .frame(width: 28, height: 28)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .background(Color.primary.opacity(0.06), in: Circle())
            .help("返回")
            .accessibilityLabel("返回")

            Text(event == nil ? "新建倒计时" : "编辑倒计时")
                .font(.system(size: 16, weight: .bold, design: .rounded))

            Spacer(minLength: 0)

            Text(event == nil ? "记录一个值得期待的时刻" : "调整名称、时间或提醒")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, Theme.horizontalPadding)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }

    // MARK: - Fields

    private var titleField: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldLabel(
                "名称",
                count: "\(title.count)/\(CountdownValidator.maxTitleLength)",
                countIsOverLimit: title.count > CountdownValidator.maxTitleLength
            )
            TextField("例如：元旦旅行、毕业典礼…", text: $title)
                .textFieldStyle(.plain)
                .font(.system(size: 13, weight: .medium))
                .focused($titleFocused)
                .padding(.horizontal, 11)
                .padding(.vertical, 9)
                .background(fieldBackground)
        }
    }

    private var emojiField: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldLabel("图标")
            HStack(spacing: 5) {
                ForEach(emojiChoices, id: \.self) { choice in
                    let selected = emoji == choice
                    Button {
                        withAnimation(.easeOut(duration: 0.12)) { emoji = choice }
                    } label: {
                        Text(choice)
                            .font(.system(size: 17))
                            .frame(width: 32, height: 32)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(selected ? Theme.accentSoft : Color.primary.opacity(0.045))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(selected ? Theme.violet.opacity(0.78) : Color.clear, lineWidth: 1.5)
                            )
                            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(selected ? "已选图标 \(choice)" : "图标 \(choice)")
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var emojiChoices: [String] {
        var choices = CountdownValidator.emojiPresets
        if !choices.contains(emoji) {
            choices.append(emoji)
        }
        return choices
    }

    private var dateField: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldLabel("目标时间")
            DatePicker("目标时间", selection: $targetDate, displayedComponents: [.date, .hourAndMinute])
                .labelsHidden()
                .datePickerStyle(.field)
                .environment(\.locale, Locale(identifier: "zh_CN"))
                .environment(\.calendar, Calendar(identifier: .gregorian))
                .environment(\.timeZone, .current)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(fieldBackground)

            HStack(spacing: 6) {
                quickChip("1 小时后") {
                    targetDate = Date().addingTimeInterval(3_600)
                }
                quickChip("明天此时") {
                    targetDate = Calendar.current.date(byAdding: .day, value: 1, to: Date())
                        ?? Date().addingTimeInterval(86_400)
                }
                quickChip("一周后") {
                    targetDate = Calendar.current.date(byAdding: .day, value: 7, to: Date())
                        ?? Date().addingTimeInterval(604_800)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func quickChip(_ label: String, action: @escaping () -> Void) -> some View {
        Button(label, action: action)
            .buttonStyle(.plain)
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundStyle(Theme.violet)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Theme.violet.opacity(0.09), in: Capsule(style: .continuous))
            .contentShape(Capsule(style: .continuous))
    }

    private var noteField: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldLabel(
                "备注（可选）",
                count: "\(note.count)/\(CountdownValidator.maxNoteLength)",
                countIsOverLimit: note.count > CountdownValidator.maxNoteLength
            )
            TextField("写下一句想记住的话…", text: $note, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.system(size: 12.5, weight: .medium))
                .lineLimit(2...3)
                .padding(.horizontal, 11)
                .padding(.vertical, 9)
                .background(fieldBackground)
        }
    }

    private var reminderField: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldLabel("提醒")
            HStack(spacing: 6) {
                ForEach(CountdownValidator.reminderPresets, id: \.self) { offset in
                    reminderChip(offset)
                }
                Spacer(minLength: 0)
            }

            if hasExpiredReminderSelection {
                Text("提前量已经过去的提醒不会触发，可以换一个更晚的目标时间。")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("首次开启提醒时，系统会询问通知权限。")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(.tertiary)
        }
    }

    private func reminderChip(_ offset: Int) -> some View {
        let selected = reminderOffsets.contains(offset)
        let shape = Capsule(style: .continuous)
        return Button {
            withAnimation(.easeOut(duration: 0.12)) {
                if selected {
                    reminderOffsets.remove(offset)
                } else {
                    reminderOffsets.insert(offset)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: selected ? "bell.fill" : "bell")
                    .font(.system(size: 9, weight: .semibold))
                Text(ReminderFormatter.label(minutesBefore: offset))
                    .font(.system(size: 10.5, weight: .semibold))
            }
            .foregroundStyle(selected ? Color.white : Color.primary.opacity(0.72))
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(
                shape.fill(
                    selected
                        ? AnyShapeStyle(Theme.brandGradient)
                        : AnyShapeStyle(Color.primary.opacity(0.055))
                )
            )
            .overlay(
                shape.strokeBorder(selected ? Color.clear : Color.primary.opacity(0.08), lineWidth: 1)
            )
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(ReminderFormatter.label(minutesBefore: offset))
        .accessibilityValue(selected ? "已开启" : "已关闭")
    }

    private var hasExpiredReminderSelection: Bool {
        let now = Date()
        return reminderOffsets.contains { offset in
            offset > 0 && targetDate.addingTimeInterval(-Double(offset) * 60) <= now
        }
    }

    private func fieldLabel(_ text: String, count: String? = nil, countIsOverLimit: Bool = false) -> some View {
        HStack {
            Text(text)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            if let count {
                Text(count)
                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                    .foregroundStyle(countIsOverLimit ? Color.red : Color.secondary.opacity(0.8))
            }
        }
    }

    private var fieldBackground: some View {
        RoundedRectangle(cornerRadius: 11, style: .continuous)
            .fill(Color.primary.opacity(0.055))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            )
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.primary.opacity(0.07))
                .frame(height: 1)
            HStack(spacing: 8) {
                Spacer(minLength: 0)
                Button("取消", action: onCancel)
                    .buttonStyle(SecondaryButtonStyle())
                    .keyboardShortcut(.cancelAction)
                Button(action: save) {
                    HStack(spacing: 6) {
                        if isSaving {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.white)
                        }
                        Text(isSaving ? "保存中…" : (event == nil ? "保存倒计时" : "保存修改"))
                    }
                }
                .buttonStyle(BrandButtonStyle(horizontalPadding: 16, verticalPadding: 8, fontSize: 12.5))
                .disabled(isSaving)
                .opacity(isSaving ? 0.72 : 1)
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, Theme.horizontalPadding)
            .padding(.top, 10)
            .padding(.bottom, 14)
        }
    }

    // MARK: - Saving

    private func save() {
        guard !isSaving else { return }
        let draft = CountdownDraft(
            title: title,
            targetDate: targetDate,
            note: note,
            emoji: emoji,
            reminderOffsets: reminderOffsets.sorted()
        )

        // Validate before asking for notification permission so a typo never triggers a prompt.
        do {
            _ = try CountdownValidator.validate(draft, now: Date())
        } catch {
            withAnimation(.easeOut(duration: 0.15)) {
                errorMessage = error.localizedDescription
            }
            return
        }

        errorMessage = nil
        isSaving = true
        let manager = notificationManager
        let needsReminders = !reminderOffsets.isEmpty

        Task { @MainActor in
            var reminderDenied = false
            if needsReminders {
                let granted = await manager.requestAuthorizationIfNeeded()
                reminderDenied = !granted
            }
            do {
                try onSave(draft)
                if reminderDenied {
                    onReminderDenied()
                }
            } catch {
                errorMessage = error.localizedDescription
            }
            isSaving = false
        }
    }
}
