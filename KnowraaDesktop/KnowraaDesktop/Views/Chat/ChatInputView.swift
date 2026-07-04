import AppKit
import SwiftUI

struct ChatInputView: View {
    @Binding var text: String
    let onSend: () -> Void

    @Environment(ChatStore.self) private var chatStore
    @FocusState private var isFocused: Bool
    @State private var isSendHovered = false
    @State private var keyMonitor: Any?

    private var hasText: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: KnowraaSpacing.sm) {
            TextField("Ask Knowraa...", text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.knowraaBodyLg)
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1...5)
                .focused($isFocused)
                .frame(minHeight: ChatInputMetrics.minHeight, alignment: .topLeading)

            if hasText {
                Button(action: sendIfPossible) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.textInverse)
                        .frame(width: ChatInputMetrics.sendButtonSize, height: ChatInputMetrics.sendButtonSize)
                        .background(
                            RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                                .fill(sendButtonColor)
                        )
                }
                .buttonStyle(.plain)
                .disabled(sendDisabled)
                .onHover { isSendHovered = $0 }
                .help("Send message")
                .animation(.knowraaFade, value: isSendHovered)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, KnowraaSpacing.lg)
        .padding(.vertical, KnowraaSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: KnowraaRadius.lg, style: .continuous)
                .fill(Color.knowraaCard)
        )
        .overlay(
            RoundedRectangle(cornerRadius: KnowraaRadius.lg, style: .continuous)
                .stroke(isFocused ? Color.knowraaTeal.opacity(0.5) : Color.knowraaBorder, lineWidth: 1)
        )
        .shadow(
            color: Color.black.opacity(KnowraaElevation.subtleOpacity),
            radius: KnowraaElevation.subtleRadius,
            y: KnowraaElevation.subtleYOffset
        )
        .animation(.knowraaFade, value: hasText)
        .onAppear {
            isFocused = true
            installKeyMonitor()
        }
        .onDisappear {
            removeKeyMonitor()
        }
        .onReceive(NotificationCenter.default.publisher(for: .knowraaFocusChat)) { _ in
            isFocused = true
        }
    }

    private var sendDisabled: Bool {
        chatStore.isStreaming || !hasText
    }

    private var sendButtonColor: Color {
        guard !sendDisabled else {
            return Color.knowraaTeal.opacity(0.35)
        }

        return isSendHovered ? .knowraaBlue : .knowraaTeal
    }

    private func sendIfPossible() {
        guard !sendDisabled else {
            return
        }

        onSend()
    }

    private func installKeyMonitor() {
        guard keyMonitor == nil else {
            return
        }

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard isFocused, event.keyCode == ChatInputMetrics.returnKeyCode else {
                return event
            }

            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

            if flags.contains(.shift) {
                return event
            }

            sendIfPossible()
            return nil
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

private enum ChatInputMetrics {
    static let minHeight: CGFloat = 22
    static let sendButtonSize: CGFloat = 28
    static let returnKeyCode: UInt16 = 36
}
