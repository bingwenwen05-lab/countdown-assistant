import AppKit
import SwiftUI
import CountdownCore

private struct EditorRoute: Identifiable {
    let id = UUID()
    let event: CountdownEvent?
}

struct ContentView: View {
    @ObservedObject var store: CountdownStore
    let notificationManager: NotificationManager
    let onQuit: () -> Void

    @State private var editorRoute: EditorRoute?
    @State private var selectedID: UUID?
    @State private var pendingDelete: CountdownEvent?
    @State private var toast: ToastMessage?
    @State private var didShowLoadError = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                if let route = editorRoute {
                    EditorView(
                        event: route.event,
                        notificationManager: notificationManager,
                        onCancel: { closeEditor() },
                        onSave: { draft in try save(draft, editing: route.event) },
                        onReminderDenied: {
                            showToast(
                                "已保存，但系统通知未开启。请到「系统设置 → 通知 → 倒计时小助手」中允许通知。",
                                isError: true
                            )
                        }
                    )
                    .id(route.id)
                    .transition(
                        .asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .trailing).combined(with: .opacity)
                        )
                    )
                } else {
                    DashboardView(
                        events: store.events,
                        selectedID: $selectedID,
                        onNew: { openEditor(for: nil) },
                        onEdit: { openEditor(for: $0) },
                        onDelete: { requestDelete($0) },
                        onQuit: onQuit,
                        onOpenDataFolder: openDataFolder
                    )
                    .transition(
                        .asymmetric(
                            insertion: .move(edge: .leading).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        )
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            if let pendingDelete, editorRoute == nil {
                DeleteConfirmationBar(
                    title: pendingDelete.title,
                    onCancel: {
                        withAnimation(.easeOut(duration: 0.15)) { self.pendingDelete = nil }
                    },
                    onConfirm: { confirmDelete(pendingDelete) }
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if let toast, pendingDelete == nil {
                ToastView(message: toast)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(width: Theme.popoverWidth, height: Theme.popoverHeight)
        .background(PopoverBackground())
        .clipped()
        .onAppear {
            if !didShowLoadError, let loadError = store.loadError {
                didShowLoadError = true
                showToast(loadError, isError: true)
            }
        }
    }

    // MARK: - Navigation

    private func openEditor(for event: CountdownEvent?) {
        toast = nil
        pendingDelete = nil
        withAnimation(.easeInOut(duration: 0.2)) {
            editorRoute = EditorRoute(event: event)
        }
    }

    private func closeEditor() {
        withAnimation(.easeInOut(duration: 0.2)) {
            editorRoute = nil
        }
    }

    private func save(_ draft: CountdownDraft, editing event: CountdownEvent?) throws {
        if let event {
            let saved = try store.update(event.id, with: draft)
            selectedID = saved.id
        } else {
            let saved = try store.add(draft)
            selectedID = saved.id
        }
        withAnimation(.easeInOut(duration: 0.2)) {
            editorRoute = nil
        }
    }

    // MARK: - Deleting

    private func requestDelete(_ event: CountdownEvent) {
        toast = nil
        withAnimation(.easeOut(duration: 0.16)) {
            pendingDelete = event
        }
    }

    private func confirmDelete(_ event: CountdownEvent) {
        do {
            try store.delete(event.id)
            if selectedID == event.id {
                selectedID = nil
            }
            withAnimation(.easeOut(duration: 0.15)) {
                pendingDelete = nil
            }
            showToast("已删除「\(CountdownMenuBar.truncated(event.title, maxLength: 14))」", isError: false)
        } catch {
            withAnimation(.easeOut(duration: 0.15)) {
                pendingDelete = nil
            }
            showToast(error.localizedDescription, isError: true)
        }
    }

    // MARK: - Helpers

    private func openDataFolder() {
        let folder = store.fileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        NSWorkspace.shared.open(folder)
    }

    private func showToast(_ text: String, isError: Bool) {
        let message = ToastMessage(text: text, isError: isError)
        withAnimation(.easeOut(duration: 0.2)) {
            toast = message
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.5) {
            guard toast?.id == message.id else { return }
            withAnimation(.easeIn(duration: 0.2)) {
                toast = nil
            }
        }
    }
}
