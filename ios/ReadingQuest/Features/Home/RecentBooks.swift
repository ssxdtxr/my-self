import SwiftUI

/// «Последние трофеи»: up to three newest books with the XP each brought.
struct RecentBooks: View {
    let books: [HomeContent.BookRow]

    var body: some View {
        if !books.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle("Последние трофеи")
                ForEach(books) { book in
                    HStack(spacing: 14) {
                        BookCover(genre: book.genre, initial: book.initial)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(book.title)
                                .font(.text(15, relativeTo: .subheadline, weight: .semibold))
                                .lineLimit(2)
                            Text(book.author)
                                .font(.text(13, relativeTo: .footnote))
                                .foregroundStyle(Color.muted)
                        }
                        Spacer(minLength: 8)
                        Text(book.xp)
                            .font(.text(12, relativeTo: .caption, weight: .bold))
                            .foregroundStyle(Color.amberInk)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: 0xFFAA3C, opacity: 0.16)))
                            .fixedSize()
                    }
                    .padding(12)
                    .glass(cornerRadius: 20)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(book.accessibilityLabel)
                }
            }
        }
    }
}
