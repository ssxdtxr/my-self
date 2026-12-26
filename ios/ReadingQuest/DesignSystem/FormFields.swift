import SwiftUI

/// A failure in a form, with the reason (board «22 · Книга не сохранилась»).
struct ErrorNote: View {
    let title: String
    let message: String

    var body: some View {
        HStack(spacing: 12) {
            Text("!")
                .font(.display(16, relativeTo: .headline))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(Circle().fill(LinearGradient(
                    colors: [Color(hex: 0xFF8A6E), .danger], startPoint: .topLeading, endPoint: .bottomTrailing
                )))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.text(14, relativeTo: .subheadline, weight: .bold))
                Text(message).font(.text(12, relativeTo: .footnote))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(Color(hex: 0x9C2346))
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.danger.opacity(0.08)))
        .accessibilityElement(children: .combine)
    }
}

/// A visible caption over its control. VoiceOver reads the caption as the control's label, not on its own.
struct LabeledField<Content: View>: View {
    let label: String
    @ViewBuilder var content: Content

    init(_ label: String, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.text(13, relativeTo: .footnote, weight: .semibold))
                .foregroundStyle(Color.muted)
                .accessibilityHidden(true)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The board's white field with a violet ring while focused.
struct QuestTextField: View {
    let label: String
    @Binding var text: String
    let focused: Bool
    /// A password: dots instead of letters.
    var secure = false

    init(_ label: String, text: Binding<String>, focused: Bool, secure: Bool = false) {
        self.label = label
        _text = text
        self.focused = focused
        self.secure = secure
    }

    var body: some View {
        Group {
            if secure {
                SecureField("", text: $text)
            } else {
                TextField("", text: $text)
            }
        }
        .font(.text(15, relativeTo: .body, weight: .medium))
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(focused ? Color.violet : Color.ink.opacity(0.14), lineWidth: 1)
        )
        .shadow(color: focused ? Color.violet.opacity(0.15) : .clear, radius: 0.1, x: 0, y: 0)
        .background(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .stroke(Color.violet.opacity(focused ? 0.15 : 0), lineWidth: 3)
                .padding(-1.5)
        )
        .accessibilityLabel(label)
    }
}
