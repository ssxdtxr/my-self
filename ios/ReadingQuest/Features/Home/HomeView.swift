import SwiftUI

/// Home screen. Only the title for now; the summary arrives in ticket 012.
struct HomeView: View {
    var body: some View {
        ScrollView {
            Text("Книжный квест")
                .font(.display(28, relativeTo: .largeTitle))
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 24)
        }
    }
}
