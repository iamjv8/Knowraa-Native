import SwiftUI

struct SourcePanelView: View {
    @Environment(ChatStore.self) private var chatStore
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            header

            Rectangle()
                .fill(Color.knowraaBorder)
                .frame(height: 1)

            ScrollView {
                VStack(spacing: KnowraaSpacing.md) {
                    ForEach(Array(chatStore.activeSources.enumerated()), id: \.element.id) { index, source in
                        SourceCardView(index: index + 1, source: source)
                    }
                }
                .padding(KnowraaSpacing.lg)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.knowraaBase)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(Color.knowraaBorder)
                .frame(width: 1)
        }
        .focusable()
        .focused($isFocused)
        .onAppear {
            isFocused = true
        }
        .onKeyPress(.escape) {
            chatStore.closeSourcePanel()
            return .handled
        }
    }

    private var header: some View {
        HStack {
            Text("Sources")
                .font(.knowraaSectionTitle)
                .foregroundStyle(Color.textPrimary)

            Text("\(chatStore.activeSources.count)")
                .font(.knowraaCaption)
                .foregroundStyle(Color.textMuted)
                .padding(.horizontal, KnowraaSpacing.sm)
                .padding(.vertical, 2)
                .background(Color.knowraaCard)
                .clipShape(Capsule())

            Spacer()

            KIconButton(icon: "xmark", size: .small, help: "Close sources") {
                chatStore.closeSourcePanel()
            }
        }
        .padding(.horizontal, KnowraaSpacing.lg)
        .padding(.vertical, KnowraaSpacing.md)
    }
}
