import SwiftUI

/// Date, «Книжный квест» and the level in a glass circle (decorative: the level card says it).
struct HomeTitle: View {
    let today: String?
    let level: Int?
    /// While the summary loads: a placeholder circle where the level will be, so nothing jumps.
    var loading = false

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                if let today {
                    Text(today)
                        .font(.text(13, relativeTo: .subheadline, weight: .medium))
                        .foregroundStyle(Color.muted)
                }
                Text("Книжный квест")
                    .font(.display(26, relativeTo: .largeTitle))
                    .tracking(-0.5)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 12)
            if let level {
                Text("\(level)")
                    .font(.display(18, relativeTo: .title3))
                    .frame(width: 52, height: 52)
                    .glass(Circle())
                    .accessibilityHidden(true)
            } else if loading {
                SkeletonBar(width: 52, height: 52, cornerRadius: 26)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
