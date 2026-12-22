import SwiftUI

/// A section that is not built yet.
struct ComingSoonView: View {
    let tab: AppTab
    var goHome: () -> Void

    var body: some View {
        PlaceholderContent(icon: tab.icon, title: tab.title, message: "Скоро здесь появится") {
            Button("На главную", action: goHome)
                .buttonStyle(InkButtonStyle())
        }
    }
}

/// Icon in a glass tile, a heading, a line of text and an action, centred.
struct PlaceholderContent<Action: View>: View {
    let icon: QuestIcon
    let title: String
    let message: String
    @ViewBuilder var action: Action

    var body: some View {
        VStack(spacing: 16) {
            QuestIconView(icon: icon, size: 56)
                .frame(width: 96, height: 96)
                .glass(cornerRadius: 32)
            Text(title)
                .font(.display(24, relativeTo: .title))
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .font(.text(16))
                .foregroundStyle(Color.muted)
            action
        }
        .multilineTextAlignment(.center)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Dark pill button from the boards.
struct InkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.text(15, relativeTo: .body, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Capsule().fill(Color.ink))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}
