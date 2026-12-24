import Foundation

/// Texts and timing of the first-launch splash (board «11 · Заставка при запуске»).
enum SplashContent {
    static let title = "Книжный квест"
    static let phrases = ["Сдуваем пыль с полок…", "Пересчитываем страницы…", "Полируем медали…"]
    static let accessibilityLabel = "Загрузка"
    /// How long the splash holds before it closes.
    static let duration: TimeInterval = 2.2
    /// How long each phrase stays.
    static let phraseStep: TimeInterval = 0.9
    /// The closing circle.
    static let closing: TimeInterval = 0.8

    /// The phrase shown `elapsed` seconds in; with Reduce Motion only the first one.
    static func phrase(at elapsed: TimeInterval, reduceMotion: Bool) -> String {
        guard !reduceMotion, let first = phrases.first else { return phrases.first ?? "" }
        let index = Int(max(0, elapsed) / phraseStep)
        return index < phrases.count ? phrases[index] : phrases.last ?? first
    }
}
