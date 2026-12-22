@testable import ReadingQuest
import UIKit
import XCTest

final class DesignSystemTests: XCTestCase {
    func testBundledFontsAreRegistered() {
        XCTAssertNotNil(UIFont(name: FontFamily.display, size: 17), "Unbounded не зарегистрирован")
        XCTAssertNotNil(UIFont(name: FontFamily.text, size: 17), "Inter не зарегистрирован")
    }

    func testEveryIconHasBothSizesInTheCatalog() {
        for icon in QuestIcon.allCases {
            for size: CGFloat in [22, 56] {
                let name = icon.assetName(size: size)
                XCTAssertNotNil(UIImage(named: name), "нет ассета \(name)")
            }
        }
    }

    func testIconDetailSwitchesAt32Points() {
        XCTAssertEqual(QuestIcon.quest.assetName(size: 26), "quest-sm")
        XCTAssertEqual(QuestIcon.quest.assetName(size: 32), "quest-lg")
        XCTAssertEqual(QuestIcon.medalFirstPage.assetName(size: 56), "medal-first-page-lg")
    }

    func testTabsInBoardOrder() {
        XCTAssertEqual(AppTab.allCases.map(\.title), ["Главная", "Полка", "Авторы", "Награды"])
    }
}
