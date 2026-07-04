import SwiftUI

@main
struct KnowraaDesktopApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @State private var appStore = AppStore()
    @State private var chatStore = ChatStore()
    @State private var documentStore = DocumentStore()
    @State private var modelDownloadStore = ModelDownloadStore()
    @State private var uiStateStore = UIStateStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appStore)
                .environment(chatStore)
                .environment(documentStore)
                .environment(modelDownloadStore)
                .environment(uiStateStore)
                .frame(minWidth: 900, minHeight: 600)
                .background(Color.knowraaBase)
        }
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unified)
        .commands {
            KnowraaCommands()
        }
    }
}
