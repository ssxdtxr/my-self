import SwiftUI

/// A glass card in place of missing data: icon, heading, text, an optional action and hint.
/// Full size for the newcomer's start; compact (icon beside the text) for a lost streak or finished quests.
struct NoticeCard: View {
    let notice: HomeContent.Notice
    let icon: QuestIcon
    var compact = false
    var iconMuted = false
    var heading: AccessibilityHeadingLevel = .h2
    var onAction: () -> Void = {}
    var onSecondaryAction: () -> Void = {}
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            // At accessibility sizes the text needs the full width: the icon goes above it.
            if compact, !typeSize.isAccessibilitySize {
                HStack(alignment: .top, spacing: 14) {
                    iconTile(size: 30, tile: 48)
                    VStack(alignment: .leading, spacing: 10) { texts }
                    Spacer(minLength: 0)
                }
            } else if compact {
                VStack(alignment: .leading, spacing: 10) {
                    iconTile(size: 30, tile: 48)
                    texts
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(spacing: 12) {
                    iconTile(size: 48, tile: 76)
                    texts
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            }
        }
        .padding(compact ? 16 : 22)
        .glass(cornerRadius: 24)
    }

    private func iconTile(size: CGFloat, tile: CGFloat) -> some View {
        QuestIconView(icon: icon, size: size, muted: iconMuted)
            .frame(width: tile, height: tile)
            .background(
                RoundedRectangle(cornerRadius: tile * 0.32, style: .continuous)
                    .fill(Color.white.opacity(0.8))
                    .overlay(
                        RoundedRectangle(cornerRadius: tile * 0.32, style: .continuous)
                            .strokeBorder(Color.ink.opacity(0.06))
                    )
            )
            .accessibilityHidden(true)
    }

    @ViewBuilder private func buttons(_ action: String) -> some View {
        Button(action, action: onAction)
            .buttonStyle(InkButtonStyle())
        if let secondary = notice.secondaryAction {
            Button(secondary, action: onSecondaryAction)
                .buttonStyle(GhostButtonStyle())
        }
    }

    @ViewBuilder private var texts: some View {
        Text(notice.title)
            .font(.display(compact ? 16 : 20, relativeTo: compact ? .headline : .title3))
            .accessibilityAddTraits(.isHeader)
            .accessibilityHeading(heading)
        Text(notice.message)
            .font(.text(14, relativeTo: .subheadline))
            .foregroundStyle(Color.muted)
            .fixedSize(horizontal: false, vertical: true)
        if let action = notice.action {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { buttons(action) }
                VStack(spacing: 10) { buttons(action) }
            }
            .padding(.top, 2)
        }
        if let hint = notice.hint {
            Text(hint)
                .font(.text(12.5, relativeTo: .footnote, weight: .medium))
                .foregroundStyle(Color.amberInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
