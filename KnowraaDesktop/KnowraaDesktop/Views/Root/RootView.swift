import AppKit
import SwiftUI

enum NavDestination: Hashable, CaseIterable {
    case chat
    case documents
    case settings
}

struct RootView: View {
    @Environment(AppStore.self) private var appStore
    @Environment(ChatStore.self) private var chatStore
    @Environment(DocumentStore.self) private var documentStore
    @Environment(UIStateStore.self) private var uiState
    @Environment(ModelDownloadStore.self) private var modelDownloadStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selection: NavDestination = .chat
    @State private var keyMonitor: Any?

    private var sidebarWidth: CGFloat {
        uiState.sidebarCollapsed
            ? KnowraaLayout.sidebarCollapsedWidth
            : KnowraaLayout.sidebarExpandedWidth
    }

    var body: some View {
        @Bindable var appStore = appStore

        Group {
            if case .error(let message) = appStore.sidecarStatus {
                SidecarErrorView(message: message)
            } else {
                mainContent
            }
        }
        .task {
            await appStore.startup(modelDownloadStore: modelDownloadStore)
        }
        .sheet(isPresented: $appStore.showOnboarding) {
            OnboardingView()
        }
        .transaction { transaction in
            guard reduceMotion else {
                return
            }

            transaction.animation = nil
            transaction.disablesAnimations = true
        }
        .onAppear {
            installKeyMonitor()
        }
        .onDisappear {
            removeKeyMonitor()
        }
        .onReceive(NotificationCenter.default.publisher(for: .knowraaOpenCommandPalette)) { _ in
            uiState.openCommandPalette()
        }
        .onReceive(NotificationCenter.default.publisher(for: .knowraaNewConversation)) { _ in
            selection = .chat
            chatStore.startNewConversation()
            NotificationCenter.default.post(name: .knowraaFocusChat, object: nil)
        }
    }

    private var mainContent: some View {
        HStack(spacing: 0) {
            SidebarView(selection: $selection)
                .frame(width: sidebarWidth)
                .background(Color.knowraaBase)

            Rectangle()
                .fill(Color.knowraaBorder)
                .frame(width: 1)

            ZStack(alignment: .trailing) {
                Group {
                    switch selection {
                    case .chat:
                        ChatView()
                    case .documents:
                        DocumentsView()
                    case .settings:
                        SettingsView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.knowraaSurface)

                if chatStore.sourcePanelOpen {
                    SourcePanelView()
                        .frame(width: KnowraaLayout.sourcePanelWidth)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                        .animation(.knowraaSlide, value: chatStore.sourcePanelOpen)
                }
            }
        }
        .background(Color.knowraaSurface)
        .ignoresSafeArea()
        .overlay(alignment: .bottom) {
            KToastOverlay()
        }
        .overlay(alignment: .topTrailing) {
            KModelDownloadPopup()
                .padding(.top, KnowraaSpacing.xl)
                .padding(.trailing, KnowraaSpacing.xl)
                .animation(.knowraaSlide, value: modelDownloadStore.isActive)
        }
        .overlay {
            if uiState.commandPaletteOpen {
                CommandPaletteView(actions: commandPaletteActions)
                    .transition(.opacity)
            }
        }
        .animation(.knowraaFade, value: uiState.commandPaletteOpen)
    }

    private var commandPaletteActions: [CommandPaletteAction] {
        [
            CommandPaletteAction(
                id: "new-chat",
                title: "New Chat",
                subtitle: "Start a fresh conversation",
                icon: "plus.bubble",
                shortcut: "⌘N"
            ) {
                NotificationCenter.default.post(name: .knowraaNewConversation, object: nil)
            },
            CommandPaletteAction(
                id: "search-docs",
                title: "Search Documents",
                subtitle: "Open the documents library",
                icon: "doc.text.magnifyingglass",
                shortcut: nil
            ) {
                selection = .documents
            },
            CommandPaletteAction(
                id: "settings",
                title: "Settings",
                subtitle: "Model, search, and storage",
                icon: "gearshape",
                shortcut: "⌘,"
            ) {
                selection = .settings
            },
            CommandPaletteAction(
                id: "switch-model",
                title: "Switch Model",
                subtitle: "Change the active LLM",
                icon: "cpu",
                shortcut: nil
            ) {
                selection = .settings
            },
            CommandPaletteAction(
                id: "focus-chat",
                title: "Focus Chat",
                subtitle: "Go to the chat composer",
                icon: "text.bubble",
                shortcut: nil
            ) {
                selection = .chat
                NotificationCenter.default.post(name: .knowraaFocusChat, object: nil)
            },
            CommandPaletteAction(
                id: "add-docs",
                title: "Add Documents",
                subtitle: "Upload files to your library",
                icon: "doc.badge.plus",
                shortcut: "⌘O"
            ) {
                selection = .documents
                NotificationCenter.default.post(name: .knowraaAddDocuments, object: nil)
            },
        ]
    }

    private func installKeyMonitor() {
        guard keyMonitor == nil else {
            return
        }

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let commandPressed = flags.contains(.command)

            if commandPressed, event.charactersIgnoringModifiers == "," {
                selection = .settings
                return nil
            }

            if commandPressed, event.charactersIgnoringModifiers?.lowercased() == "k" {
                if uiState.commandPaletteOpen {
                    uiState.closeCommandPalette()
                } else {
                    uiState.openCommandPalette()
                }
                return nil
            }

            if event.keyCode == 53, uiState.commandPaletteOpen {
                uiState.closeCommandPalette()
                return nil
            }

            return event
        }
    }

    private func removeKeyMonitor() {
        guard let keyMonitor else {
            return
        }

        NSEvent.removeMonitor(keyMonitor)
        self.keyMonitor = nil
    }
}

struct SidecarErrorView: View {
    @Environment(AppStore.self) private var appStore
    @Environment(ModelDownloadStore.self) private var modelDownloadStore
    let message: String

    var body: some View {
        VStack(spacing: KnowraaSpacing.xl) {
            KnowraaLogoView(isGenerating: false)
                .frame(width: 72, height: 72)

            Text("Knowraa couldn't start")
                .font(.knowraaPageTitle)
                .foregroundStyle(Color.textPrimary)

            Text(message)
                .font(.knowraaBodyMd)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 400)

            KButton("Restart Knowraa", variant: .primary) {
                Task {
                    await appStore.startup(modelDownloadStore: modelDownloadStore)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.knowraaBase)
    }
}
