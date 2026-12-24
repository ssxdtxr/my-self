import SwiftUI

/// Bottom navigation from the board: an icon-only glass capsule and a separate white glass "add" button.
struct TabBar: View {
    @Binding var selection: AppTab
    /// The active tab was tapped again.
    var onReselect: (AppTab) -> Void = { _ in }
    var onAdd: () -> Void
    @State private var addTaps = 0

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 2) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    tabButton(tab)
                }
            }
            .padding(7)
            .frame(height: 66)
            .glass(Capsule())

            Button {
                addTaps += 1
                onAdd()
            } label: {
                QuestIconView(icon: .plus, size: 30)
                    .frame(width: 66, height: 66)
                    .glass(Circle(), tint: .white.opacity(0.82))
                    .overlay(Circle().strokeBorder(Color.violet.opacity(0.14), lineWidth: 1))
                    .shadow(color: .violet.opacity(0.22), radius: 14, y: 12)
                    .contentShape(Circle())
            }
            .buttonStyle(SpringPressStyle())
            .sensoryFeedback(.impact(weight: .light), trigger: addTaps)
            .accessibilityLabel("Добавить прочитанную книгу")
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func tabButton(_ tab: AppTab) -> some View {
        let isSelected = selection == tab
        return Button {
            if isSelected { onReselect(tab) } else { selection = tab }
        } label: {
            QuestIconView(icon: tab.icon, size: 26, muted: !isSelected)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(Color.violet.opacity(0.12))
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.9), lineWidth: 1))
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(SpringPressStyle())
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
