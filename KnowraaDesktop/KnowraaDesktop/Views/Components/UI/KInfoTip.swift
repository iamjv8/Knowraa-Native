import SwiftUI

struct KInfoTip: View {
    let text: String

    var body: some View {
        Image(systemName: "info.circle")
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(Color.textMuted)
            .help(text)
    }
}
