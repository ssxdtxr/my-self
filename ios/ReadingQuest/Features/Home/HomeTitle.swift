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
            AccountButton()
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

/// Opens «Аккаунт»: a person when the books live on the phone, the reader's initial when signed in.
struct AccountButton: View {
    @Environment(Account.self) private var account: Account?

    var body: some View {
        if let account {
            Button { account.openSheet() } label: {
                Group {
                    if let name = account.session?.name, let initial = name.first {
                        Text(String(initial).uppercased())
                            .font(.display(17, relativeTo: .title3))
                            .foregroundStyle(Color.violet)
                    } else {
                        Image(systemName: "person.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.muted)
                    }
                }
                .frame(width: 44, height: 44)
                .glass(Circle())
            }
            .buttonStyle(SpringPressStyle())
            .accessibilityLabel(account.buttonLabel)
        }
    }
}
