import SwiftUI

struct CommandPaletteAction: Identifiable {
    let id: String
    let title: String
    let subtitle: String?
    let icon: String
    let shortcut: String?
    let action: () -> Void
}

struct CommandPaletteView: View {
    @Environment(UIStateStore.self) private var uiState
    @Environment(\.dismiss) private var dismiss

    let actions: [CommandPaletteAction]

    @State private var query = ""
    @State private var selectedIndex = 0
    @FocusState private var isSearchFocused: Bool

    private var filteredActions: [CommandPaletteAction] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return actions
        }

        return actions.filter {
            $0.title.localizedCaseInsensitiveContains(trimmed)
                || ($0.subtitle?.localizedCaseInsensitiveContains(trimmed) ?? false)
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture {
                    close()
                }

            VStack(spacing: 0) {
                HStack(spacing: KnowraaSpacing.md) {
                    Image(systemName: "magnifyingglass")
                        .font(.knowraaBodyMd)
                        .foregroundStyle(Color.textMuted)

                    TextField("Search commands…", text: $query)
                        .textFieldStyle(.plain)
                        .font(.knowraaBodyLg)
                        .foregroundStyle(Color.textPrimary)
                        .focused($isSearchFocused)
                        .onSubmit {
                            runSelectedAction()
                        }
                }
                .padding(.horizontal, KnowraaSpacing.lg)
                .padding(.vertical, KnowraaSpacing.md)

                Rectangle()
                    .fill(Color.knowraaBorder)
                    .frame(height: 1)

                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(filteredActions.enumerated()), id: \.element.id) { index, action in
                            CommandPaletteRow(
                                action: action,
                                isSelected: index == selectedIndex
                            ) {
                                run(action)
                            }
                            .onHover { hovering in
                                if hovering {
                                    selectedIndex = index
                                }
                            }
                        }
                    }
                    .padding(.vertical, KnowraaSpacing.sm)
                }
                .frame(maxHeight: 320)
            }
            .frame(width: KnowraaLayout.commandPaletteWidth)
            .background(Color.knowraaElevated)
            .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.lg, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: KnowraaRadius.lg, style: .continuous)
                    .stroke(Color.knowraaBorderBright, lineWidth: 1)
            )
            .shadow(
                color: Color.black.opacity(KnowraaElevation.floatingOpacity),
                radius: KnowraaElevation.floatingRadius,
                y: KnowraaElevation.floatingYOffset
            )
        }
        .onAppear {
            isSearchFocused = true
            selectedIndex = 0
        }
        .onChange(of: query) { _, _ in
            selectedIndex = 0
        }
        .onKeyPress(.upArrow) {
            selectedIndex = max(0, selectedIndex - 1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            selectedIndex = min(max(0, filteredActions.count - 1), selectedIndex + 1)
            return .handled
        }
        .onKeyPress(.escape) {
            close()
            return .handled
        }
    }

    private func runSelectedAction() {
        guard filteredActions.indices.contains(selectedIndex) else {
            return
        }

        run(filteredActions[selectedIndex])
    }

    private func run(_ action: CommandPaletteAction) {
        close()
        action.action()
    }

    private func close() {
        uiState.closeCommandPalette()
    }
}

private struct CommandPaletteRow: View {
    let action: CommandPaletteAction
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: KnowraaSpacing.md) {
                Image(systemName: action.icon)
                    .font(.knowraaBodyMd)
                    .foregroundStyle(isSelected ? Color.knowraaTeal : Color.textSecondary)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(action.title)
                        .font(.knowraaBodyMd.weight(.medium))
                        .foregroundStyle(Color.textPrimary)

                    if let subtitle = action.subtitle {
                        Text(subtitle)
                            .font(.knowraaCaption)
                            .foregroundStyle(Color.textMuted)
                    }
                }

                Spacer()

                if let shortcut = action.shortcut {
                    Text(shortcut)
                        .font(.knowraaMonoSm)
                        .foregroundStyle(Color.textMuted)
                        .padding(.horizontal, KnowraaSpacing.sm)
                        .padding(.vertical, KnowraaSpacing.xs)
                        .background(Color.knowraaCard)
                        .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.sm, style: .continuous))
                }
            }
            .padding(.horizontal, KnowraaSpacing.lg)
            .padding(.vertical, KnowraaSpacing.sm)
            .background(isSelected ? Color.knowraaTealDim : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
