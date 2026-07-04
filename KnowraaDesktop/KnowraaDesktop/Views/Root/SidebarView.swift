import SwiftUI

struct SidebarView: View {
    @Binding var selection: NavDestination
    @Environment(AppStore.self) private var appStore
    @Environment(ChatStore.self) private var chatStore
    @Environment(UIStateStore.self) private var uiState

    private var isCollapsed: Bool { uiState.sidebarCollapsed }
    private var sidebarWidth: CGFloat {
        isCollapsed ? KnowraaLayout.sidebarCollapsedWidth : KnowraaLayout.sidebarExpandedWidth
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear
                .frame(height: SidebarMetrics.titleBarHeight)
                .contentShape(Rectangle())

            brandHeader
                .padding(.horizontal, isCollapsed ? KnowraaSpacing.sm : KnowraaSpacing.lg)
                .padding(.bottom, KnowraaSpacing.lg)

            if !isCollapsed {
                modelStatusPill
                    .padding(.horizontal, KnowraaSpacing.lg)
                    .padding(.bottom, KnowraaSpacing.xl)
            } else {
                collapsedStatusDot
                    .padding(.bottom, KnowraaSpacing.lg)
            }

            navigationItems
                .padding(.horizontal, isCollapsed ? KnowraaSpacing.sm : KnowraaSpacing.md)

            Spacer()

            bottomSection
                .padding(.horizontal, isCollapsed ? KnowraaSpacing.sm : KnowraaSpacing.md)
                .padding(.bottom, KnowraaSpacing.lg)
        }
        .frame(width: sidebarWidth)
        .animation(.knowraaSlide, value: isCollapsed)
    }

    private var brandHeader: some View {
        HStack(spacing: KnowraaSpacing.sm) {
            KnowraaLogoView(isGenerating: chatStore.isStreaming)
                .frame(width: SidebarMetrics.logoSize, height: SidebarMetrics.logoSize)

            if !isCollapsed {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Knowraa")
                        .font(.knowraaWordmark)
                        .foregroundStyle(Color.textPrimary)

                    Text("Private Local AI")
                        .font(.knowraaCaption)
                        .foregroundStyle(Color.textMuted)
                }

                Spacer()

                KIconButton(icon: "sidebar.left", size: .small, help: "Collapse sidebar") {
                    uiState.toggleSidebar()
                }
            }
        }
    }

    private var modelStatusPill: some View {
        HStack(spacing: KnowraaSpacing.sm) {
            ModelStatusDot()

            Text(modelStatusText)
                .font(.knowraaCaption)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, KnowraaSpacing.md)
        .frame(maxWidth: .infinity, minHeight: SidebarMetrics.statusPillHeight, alignment: .leading)
        .background(Color.knowraaCard)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(Color.knowraaBorder, lineWidth: 1)
        )
    }

    private var modelStatusText: String {
        if appStore.llmLoaded {
            return "Model ready"
        }

        if !appStore.activeModel.isEmpty {
            return "Model unloaded"
        }

        return "Model setup"
    }

    private var collapsedStatusDot: some View {
        HStack {
            Spacer()
            ModelStatusDot()
            Spacer()
        }
    }

    private var navigationItems: some View {
        VStack(spacing: KnowraaSpacing.xs) {
            NavItem(
                icon: "text.bubble",
                label: "Chat",
                destination: .chat,
                selection: $selection,
                collapsed: isCollapsed
            )

            NavItem(
                icon: "doc.text",
                label: "Documents",
                destination: .documents,
                selection: $selection,
                collapsed: isCollapsed
            )

            NavItem(
                icon: "gearshape",
                label: "Settings",
                destination: .settings,
                selection: $selection,
                collapsed: isCollapsed
            )
        }
    }

    private var bottomSection: some View {
        VStack(spacing: KnowraaSpacing.xs) {
            if isCollapsed {
                KIconButton(icon: "sidebar.right", size: .small, help: "Expand sidebar") {
                    uiState.toggleSidebar()
                }
                .frame(maxWidth: .infinity)
            } else {
                UtilityItem(icon: "questionmark.circle", label: "Help", collapsed: false) {}
                UtilityItem(icon: "envelope", label: "Feedback", collapsed: false) {}

                Text(appVersion)
                    .font(.knowraaCaption)
                    .foregroundStyle(Color.textMuted)
                    .padding(.horizontal, KnowraaSpacing.md)
                    .padding(.top, KnowraaSpacing.sm)
            }
        }
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        return "v\(version)"
    }
}

struct NavItem: View {
    let icon: String
    let label: String
    let destination: NavDestination
    @Binding var selection: NavDestination
    var collapsed: Bool = false

    @State private var isHovered = false

    private var isActive: Bool {
        selection == destination
    }

    var body: some View {
        Button {
            selection = destination
        } label: {
            HStack(spacing: KnowraaSpacing.md) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: isActive ? .semibold : .regular))
                    .foregroundStyle(foregroundColor)
                    .frame(width: SidebarMetrics.iconSize, height: SidebarMetrics.iconSize)

                if !collapsed {
                    Text(label)
                        .font(.knowraaBodyMd.weight(isActive ? .medium : .regular))
                        .foregroundStyle(foregroundColor)

                    Spacer()
                }
            }
            .padding(.horizontal, collapsed ? KnowraaSpacing.sm : KnowraaSpacing.md)
            .frame(height: SidebarMetrics.navItemHeight)
            .frame(maxWidth: .infinity, alignment: collapsed ? .center : .leading)
            .background(
                RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                    .fill(backgroundColor)
            )
            .overlay(alignment: .leading) {
                if isActive && !collapsed {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(Color.knowraaTeal)
                        .frame(width: 3, height: 20)
                        .offset(x: -KnowraaSpacing.xs)
                }
            }
        }
        .buttonStyle(.plain)
        .help(label)
        .onHover { isHovered = $0 }
        .animation(.knowraaFade, value: isActive)
        .animation(.knowraaFade, value: isHovered)
    }

    private var foregroundColor: Color {
        if isActive {
            return .knowraaTeal
        }

        return isHovered ? .textPrimary : .textSecondary
    }

    private var backgroundColor: Color {
        if isActive {
            return .knowraaTealDim.opacity(0.5)
        }

        return isHovered ? .knowraaElevated.opacity(0.6) : .clear
    }
}

private struct UtilityItem: View {
    let icon: String
    let label: String
    var collapsed: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: KnowraaSpacing.md) {
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundStyle(isHovered ? Color.textPrimary : Color.textSecondary)
                    .frame(width: SidebarMetrics.iconSize, height: SidebarMetrics.iconSize)

                if !collapsed {
                    Text(label)
                        .font(.knowraaBodyMd)
                        .foregroundStyle(isHovered ? Color.textPrimary : Color.textSecondary)

                    Spacer()
                }
            }
            .padding(.horizontal, KnowraaSpacing.md)
            .frame(height: SidebarMetrics.navItemHeight)
            .background(
                RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                    .fill(isHovered ? Color.knowraaElevated.opacity(0.6) : Color.clear)
            )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(.knowraaFade, value: isHovered)
    }
}

struct ModelStatusDot: View {
    @Environment(AppStore.self) private var appStore

    var body: some View {
        Circle()
            .fill(statusColor)
            .frame(width: SidebarMetrics.statusDotSize, height: SidebarMetrics.statusDotSize)
            .help(statusTooltip)
    }

    private var statusColor: Color {
        switch appStore.sidecarStatus {
        case .ready where appStore.llmLoaded:
            return .statusSuccess
        case .ready:
            return .statusWarning
        case .starting:
            return .statusWarning
        case .error:
            return .statusError
        }
    }

    private var statusTooltip: String {
        switch appStore.sidecarStatus {
        case .ready where appStore.llmLoaded:
            return appStore.activeModel.isEmpty ? "Model ready" : "Model ready: \(appStore.activeModel)"
        case .ready where !appStore.activeModel.isEmpty:
            return "Model unloaded. Load it from Settings when you want to chat."
        case .ready where !appStore.ragModelsReady:
            return "Preparing local search models"
        case .ready:
            return "Sidecar ready. Model not loaded."
        case .starting:
            return "Starting Knowraa..."
        case .error(let message):
            return "Error: \(message)"
        }
    }
}

private enum SidebarMetrics {
    static let titleBarHeight: CGFloat = 40
    static let logoSize: CGFloat = 32
    static let iconSize: CGFloat = 22
    static let navItemHeight: CGFloat = 40
    static let statusDotSize: CGFloat = 8
    static let statusPillHeight: CGFloat = 32
}
