import SwiftUI

struct KnowraaCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Chat") {
                NotificationCenter.default.post(name: .knowraaNewConversation, object: nil)
            }
            .keyboardShortcut("n", modifiers: .command)

            Divider()

            Button("Add Documents…") {
                NotificationCenter.default.post(name: .knowraaAddDocuments, object: nil)
            }
            .keyboardShortcut("o", modifiers: .command)
        }

        CommandMenu("Chat") {
            Button("Command Palette…") {
                NotificationCenter.default.post(name: .knowraaOpenCommandPalette, object: nil)
            }
            .keyboardShortcut("k", modifiers: .command)
        }
    }
}

extension Notification.Name {
    static let knowraaAddDocuments = Notification.Name("knowraa.addDocuments")
    static let knowraaNewConversation = Notification.Name("knowraa.newConversation")
    static let knowraaFocusChat = Notification.Name("knowraa.focusChat")
    static let knowraaOpenCommandPalette = Notification.Name("knowraa.openCommandPalette")
}
