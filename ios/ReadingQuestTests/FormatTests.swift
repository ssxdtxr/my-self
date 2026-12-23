@testable import ReadingQuest
import XCTest

/// Same cases as `src/shared/lib/format/format.test.ts`.
final class FormatTests: XCTestCase {
    private let books = PluralForms("книга", "книги", "книг")

    func testRussianPlural() {
        let cases: [(Int, String)] = [
            (0, "книг"), (1, "книга"), (2, "книги"), (5, "книг"), (11, "книг"), (12, "книг"),
            (21, "книга"), (22, "книги"), (111, "книг"), (3120, "книг"),
        ]
        for (count, word) in cases {
            XCTAssertEqual(Format.plural(count, books), word, "\(count)")
        }
    }

    func testGroupsThousandsWithANonBreakingSpace() {
        XCTAssertEqual(Format.number(1758), "1\u{00A0}758")
        XCTAssertEqual(Format.number(1_234_567), "1\u{00A0}234\u{00A0}567")
        XCTAssertEqual(Format.number(42), "42")
    }

    func testShortensThousands() {
        XCTAssertEqual(Format.compact(999), "999")
        XCTAssertEqual(Format.compact(3120), "3,1k")
        XCTAssertEqual(Format.compact(3199), "3,1k")
        XCTAssertEqual(Format.compact(2000), "2k")
    }

    func testFormatsDatesInRussian() {
        XCTAssertEqual(Format.today(testNow), "Среда, 16 декабря")
        XCTAssertEqual(Format.dayMonth("2026-10-26"), "26.10")
        XCTAssertEqual(Format.dayMonth("2026-12-07"), "7.12")
        XCTAssertEqual(Format.dayMonthLong("2026-10-26"), "26 октября")
    }
}
