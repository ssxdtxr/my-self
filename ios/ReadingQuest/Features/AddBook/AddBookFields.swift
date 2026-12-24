import SwiftUI

/// Six genre pills; the chosen one is dark.
struct GenrePicker: View {
    @Binding var selection: Genre
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(Genre.allCases, id: \.self) { genre in
                let selected = genre == selection
                Button {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.6)) {
                        selection = genre
                    }
                } label: {
                    Text(genre.rawValue)
                        .font(.text(13, relativeTo: .footnote, weight: .semibold))
                        .foregroundStyle(selected ? .white : Color(hex: 0x4A4460))
                        .padding(.horizontal, 14)
                        .frame(minHeight: 36)
                        .background(Capsule().fill(selected ? Color.ink : .white))
                        .overlay(Capsule().strokeBorder(selected ? Color.ink : Color.ink.opacity(0.12)))
                        .contentShape(Capsule())
                }
                .buttonStyle(SpringPressStyle())
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: selection)
    }
}

/// Five stars; VoiceOver gets one adjustable «Оценка, N из 5».
@MainActor
struct RatingStars: View {
    let model: AddBookModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            ForEach(1 ... 5, id: \.self) { value in
                Button {
                    model.rating = value
                } label: {
                    Image(systemName: "star.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(value <= model.rating ? Color.gold : Color.ink.opacity(0.15))
                        .scaleEffect(value == model.rating && !reduceMotion ? 1.12 : 1)
                        .frame(width: 40, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.45), value: model.rating)
        .sensoryFeedback(.selection, trigger: model.rating)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Оценка")
        .accessibilityValue(model.ratingValue)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: model.adjustRating(by: 1)
            case .decrement: model.adjustRating(by: -1)
            @unknown default: break
            }
        }
    }
}

/// «15.12.2026» in the board's field; the system date picker opens on tap.
struct DateField: View {
    @Binding var date: Date
    let latest: Date

    var body: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.ink.opacity(0.14))
                )
            Text(date, format: .dateTime.day(.twoDigits).month(.twoDigits).year())
                .font(.text(15, relativeTo: .body, weight: .medium))
                .foregroundStyle(Color.ink)
                .padding(.horizontal, 14)
                .accessibilityHidden(true)
            // The real picker sits on top, drawn clear, so a tap opens it and VoiceOver reads it.
            DatePicker("Дочитал(а)", selection: $date, in: ...latest, displayedComponents: .date)
                .labelsHidden()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .colorMultiply(.clear)
        }
        .frame(minHeight: 48)
        .environment(\.locale, Locale(identifier: "ru_RU"))
    }
}
