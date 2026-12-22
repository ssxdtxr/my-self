import SwiftUI

/// Stand-in for the add-book form (next spec). Closes with a swipe down or «Закрыть».
struct AddBookPlaceholderSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        PlaceholderContent(
            icon: .plus,
            title: "Новая книга",
            message: "Скоро здесь можно будет добавить книгу"
        ) {
            Button("Закрыть") { dismiss() }
                .buttonStyle(InkButtonStyle())
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(.regularMaterial)
    }
}
