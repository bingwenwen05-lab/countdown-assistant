import SwiftUI

@main
struct CountdownAssistantApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // This is a menu bar accessory app. The status item and popover are owned
        // by AppDelegate, so no regular window scene is needed.
        Settings {
            EmptyView()
        }
    }
}
