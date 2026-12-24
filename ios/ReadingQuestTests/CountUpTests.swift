@testable import ReadingQuest
import XCTest

final class CountUpTests: XCTestCase {
    func testProgressEasesOutOverASecond() {
        XCTAssertEqual(CountUp.progress(elapsed: 0, reduceMotion: false), 0)
        XCTAssertEqual(CountUp.progress(elapsed: 1, reduceMotion: false), 1)
        XCTAssertEqual(CountUp.progress(elapsed: 5, reduceMotion: false), 1)
        XCTAssertGreaterThan(CountUp.progress(elapsed: 0.5, reduceMotion: false), 0.5, "ease-out runs ahead")
        XCTAssertEqual(CountUp.duration, 1, accuracy: 0.01)
    }

    func testTheFirstFrameAlreadyMoves() {
        XCTAssertGreaterThan(CountUp.progress(elapsed: 1.0 / 60, reduceMotion: false), 0)
    }

    func testReduceMotionGivesTheFinalValueAtOnce() {
        XCTAssertEqual(CountUp.progress(elapsed: 0, reduceMotion: true), 1)
        XCTAssertEqual(
            CountUp.text(Format.number(1758), progress: CountUp.progress(elapsed: 0.1, reduceMotion: true)),
            Format.number(1758)
        )
    }

    func testTextScalesTheNumberAndKeepsItsFormat() {
        XCTAssertEqual(CountUp.text(Format.number(1758), progress: 1), Format.number(1758))
        XCTAssertEqual(CountUp.text(Format.number(1758), progress: 0), "0")
        XCTAssertEqual(CountUp.text(Format.number(1758), progress: 0.5), "879")
        XCTAssertEqual(CountUp.text("9", progress: 0.5), "5")
        XCTAssertEqual(CountUp.text("3,1k", progress: 1), "3,1k")
        XCTAssertEqual(CountUp.text("3,1k", progress: 0.5), "1,6k")
        XCTAssertEqual(CountUp.text("3,1k", progress: 0), "0k")
        XCTAssertEqual(CountUp.text(Format.number(12345), progress: 0.1), Format.number(1235))
        XCTAssertEqual(CountUp.text("—", progress: 0.3), "—", "no number, no change")
    }
}
