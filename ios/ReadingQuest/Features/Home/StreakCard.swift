import SwiftUI

/// Weeks in a row with a book, and the chain of the last eight weeks.
struct StreakCard: View {
    let streak: HomeContent.Streak

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                QuestIconView(icon: .flame, size: 40)
                    .frame(width: 54, height: 54)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(LinearGradient(
                                colors: [Color(hex: 0xFFF3E4), Color(hex: 0xFFE1E8)],
                                startPoint: .top, endPoint: .bottom
                            ))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(Color(hex: 0xFF8C5A, opacity: 0.18))
                            )
                    )
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(streak.count)
                            .font(.display(26, relativeTo: .title))
                            .foregroundStyle(Color(hex: 0xE5612F))
                        Text(streak.unit)
                            .font(.text(15, relativeTo: .subheadline, weight: .bold))
                    }
                    if streak.thisWeekCounted {
                        HStack(spacing: 4) {
                            QuestIconView(icon: .check, size: 16)
                            Text(streak.status)
                        }
                        .font(.text(12, relativeTo: .caption, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x13875F))
                    } else {
                        Text(streak.status)
                            .font(.text(12, relativeTo: .caption, weight: .semibold))
                            .foregroundStyle(Color.amberInk)
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(streak.accessibilityLabel)

            // Eight dots in a row: the captions stop growing at xLarge (VoiceOver reads every week as a phrase).
            WeekChain(weeks: streak.weeks)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 14)
        .glass(cornerRadius: 24)
        .accessibilityElement(children: .contain)
    }
}

private struct WeekChain: View {
    let weeks: [HomeContent.Week]

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(weeks.enumerated()), id: \.element.id) { index, week in
                if index > 0 { Spacer(minLength: 0) }
                WeekDot(week: week)
            }
        }
        .background(alignment: .top) {
            LinearGradient(
                colors: [Color(hex: 0xFF9F5A, opacity: 0.3), Color(hex: 0xFF9F5A)],
                startPoint: .leading, endPoint: .trailing
            )
            .frame(height: 3)
            .clipShape(Capsule())
            .padding(.horizontal, 15)
            .padding(.top, 14)
            .accessibilityHidden(true)
        }
    }
}

private struct WeekDot: View {
    let week: HomeContent.Week

    var body: some View {
        VStack(spacing: 5) {
            QuestIconView(icon: .flame, size: 20, muted: !week.active)
                .frame(width: 30, height: 30)
                .background(Circle().fill(.white))
                .overlay(Circle().strokeBorder(ring, lineWidth: week.isCurrent ? 2.5 : 2))
                .shadow(color: glow, radius: week.isCurrent ? 8 : 5, y: week.isCurrent ? 6 : 4)
                .scaleEffect(week.isCurrent ? 1.18 : 1)
            Text(week.caption)
                .font(.text(10.5, relativeTo: .caption2, weight: week.isCurrent ? .bold : .regular))
                .foregroundStyle(week.isCurrent ? Color.ink : Color.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(week.accessibilityLabel)
    }

    private var ring: Color {
        if week.isCurrent { return .gold }
        return week.active ? Color(hex: 0xFF9F5A, opacity: 0.45) : Color.ink.opacity(0.1)
    }

    private var glow: Color {
        if week.isCurrent { return Color.gold.opacity(0.35) }
        return week.active ? Color(hex: 0xFF7850, opacity: 0.15) : .clear
    }
}
