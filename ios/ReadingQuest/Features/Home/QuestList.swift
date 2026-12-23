import SwiftUI

/// «Квесты недели»: icon, title, progress, reward and status of each quest.
struct QuestList: View {
    let quests: [HomeContent.QuestRow]
    /// Every quest is done: when the next ones come, as a sub-heading of the section.
    var done: HomeContent.Notice?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("Квесты недели")
            if let done {
                NoticeCard(notice: done, icon: .check, compact: true, heading: .h3)
            }
            ForEach(quests) { quest in
                QuestRowView(quest: quest)
            }
        }
    }
}

private struct QuestRowView: View {
    let quest: HomeContent.QuestRow

    var body: some View {
        HStack(spacing: 14) {
            QuestIconView(icon: quest.icon, size: 26)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Color.white.opacity(0.78)))
                .overlay(Circle().strokeBorder(Color.ink.opacity(0.06)))
                .shadow(color: Color(hex: 0x3C2882, opacity: 0.08), radius: 6, y: 4)
            VStack(alignment: .leading, spacing: 8) {
                Text(quest.title)
                    .font(.text(14, relativeTo: .subheadline, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.ink.opacity(0.08))
                        Capsule().fill(Color.mint).frame(width: proxy.size.width * quest.fraction)
                    }
                }
                .frame(height: 6)
            }
            VStack(alignment: .trailing, spacing: 2) {
                Text(quest.reward)
                    .font(.text(13, relativeTo: .footnote, weight: .bold))
                    .foregroundStyle(Color.amberInk)
                Text(quest.status)
                    .font(.text(12, relativeTo: .caption))
                    .foregroundStyle(Color.muted)
            }
            .fixedSize()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .glass(cornerRadius: 20)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(quest.accessibilityLabel)
    }
}

/// Heading of a home section.
struct SectionTitle: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.display(16, relativeTo: .headline))
            .padding(.horizontal, 4)
            .padding(.top, 8)
            .accessibilityAddTraits(.isHeader)
            .accessibilityHeading(.h2)
    }
}
