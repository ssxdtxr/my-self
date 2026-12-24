import SwiftUI

/// Books, authors and pages. At accessibility text sizes the tiles stack into a column.
struct StatsRow: View {
    let stats: [HomeContent.Stat]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 10))
            : AnyLayout(HStackLayout(spacing: 10))
        layout {
            ForEach(stats) { stat in
                VStack(alignment: .leading, spacing: 2) {
                    CountingText(text: stat.value)
                        .font(.display(22, relativeTo: .title2))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(stat.label)
                        .font(.text(12, relativeTo: .caption))
                        .foregroundStyle(Color.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 14)
                .glass(cornerRadius: 20)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(stat.accessibilityLabel)
            }
        }
    }
}
