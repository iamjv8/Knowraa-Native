import Foundation
import Observation
import SwiftUI

@Observable
final class UIStateStore {
    var sidebarCollapsed: Bool {
        didSet { UserDefaults.standard.set(sidebarCollapsed, forKey: Keys.sidebarCollapsed) }
    }

    var commandPaletteOpen = false

    init() {
        sidebarCollapsed = UserDefaults.standard.bool(forKey: Keys.sidebarCollapsed)
    }

    func toggleSidebar() {
        withAnimation(.knowraaSlide) {
            sidebarCollapsed.toggle()
        }
    }

    func openCommandPalette() {
        withAnimation(.knowraaFade) {
            commandPaletteOpen = true
        }
    }

    func closeCommandPalette() {
        withAnimation(.knowraaFade) {
            commandPaletteOpen = false
        }
    }

    private enum Keys {
        static let sidebarCollapsed = "knowraa.sidebarCollapsed"
    }
}
