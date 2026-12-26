import XCTest

final class AccountUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-scenario", "demo", "-now", "2026-12-16", "-latency", "0", "-persist", "0", "-firstLaunch", "0",
            "-account", "mock",
        ] + extra
        app.launch()
        return app
    }

    @MainActor
    func openAccount(_ app: XCUIApplication, label: String = "Аккаунт") {
        let button = app.buttons[label]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        XCTAssertTrue(app.staticTexts["Аккаунт"].waitForExistence(timeout: 3))
    }

    /// An error note reads as one phrase: «Не удалось войти, Неверное имя или пароль».
    @MainActor
    func note(_ app: XCUIApplication, _ text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    @MainActor
    func fill(_ app: XCUIApplication, name: String, password: String) {
        let server = app.textFields["Сервер"]
        server.tap()
        dismissKeyboardTip(app)
        server.typeText("quest.example.com")
        let nameField = app.textFields["Имя"]
        nameField.tap()
        nameField.typeText(name)
        let passwordField = app.secureTextFields["Пароль"]
        passwordField.tap()
        // Digits only: the simulator's secure field drops letters that UI tests type.
        passwordField.typeText(password)
    }

    @MainActor
    func testTheSheetWithoutAnAccount() {
        let app = launch()
        openAccount(app)
        XCTAssertTrue(
            app.staticTexts["Книги хранятся только на этом телефоне. Войди, чтобы полка жила на сервере."]
                .exists
        )
        XCTAssertTrue(app.textFields["Сервер"].exists)
        XCTAssertTrue(app.textFields["Имя"].exists)
        XCTAssertTrue(app.secureTextFields["Пароль"].exists)
        XCTAssertFalse(app.buttons["Войти"].isEnabled)
        XCTAssertFalse(app.buttons["Создать аккаунт"].isEnabled)
        saveScreenshot("account-offline")
    }

    @MainActor
    func testSigningInMovesTheAppToTheServer() {
        let app = launch(["-latency", "800"])
        XCTAssertTrue(app.staticTexts["Мастер и Маргарита"].waitForExistence(timeout: 6), "the phone's demo shelf")
        openAccount(app)
        fill(app, name: "lena", password: "12345678")
        XCTAssertTrue(app.buttons["Войти"].isEnabled)
        app.buttons["Войти"].tap()
        saveScreenshot("account-signing-in")
        XCTAssertTrue(app.buttons["Аккаунт: lena"].waitForExistence(timeout: 6))
        XCTAssertFalse(
            app.staticTexts["Книги хранятся только на этом телефоне. Войди, чтобы полка жила на сервере."]
                .exists
        )
        XCTAssertTrue(app.staticTexts["Маленький принц"].waitForExistence(timeout: 6), "the account's shelf")
        XCTAssertFalse(app.staticTexts["Мастер и Маргарита"].exists)
        saveScreenshot("account-home-signed-in")
    }

    @MainActor
    func testAWrongPasswordKeepsWhatWasTyped() {
        let app = launch()
        openAccount(app)
        fill(app, name: "lena", password: "00000000")
        app.buttons["Войти"].tap()
        XCTAssertTrue(note(app, "Неверное имя или пароль").waitForExistence(timeout: 3))
        XCTAssertTrue(note(app, "Не удалось войти").exists)
        XCTAssertEqual(app.textFields["Имя"].value as? String, "lena")
        XCTAssertEqual(app.textFields["Сервер"].value as? String, "quest.example.com")
        XCTAssertEqual((app.secureTextFields["Пароль"].value as? String)?.count, 8, "the password stays too")
        saveScreenshot("account-error")
    }

    @MainActor
    func testCreatingAnAccount() {
        let app = launch()
        openAccount(app)
        fill(app, name: "занято", password: "12345678")
        app.buttons["Создать аккаунт"].tap()
        XCTAssertTrue(note(app, "Это имя уже занято").waitForExistence(timeout: 3))
        XCTAssertTrue(note(app, "Аккаунт не создан").exists)
        let name = app.textFields["Имя"]
        name.tap()
        name.typeText(XCUIKeyboardKey.delete.rawValue.repeated(6) + "lena2")
        app.buttons["Создать аккаунт"].tap()
        XCTAssertTrue(app.buttons["Аккаунт: lena2"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testSigningOut() {
        let app = launch(["-session", "lena"])
        XCTAssertTrue(app.staticTexts["Маленький принц"].waitForExistence(timeout: 6))
        openAccount(app, label: "Аккаунт: lena")
        XCTAssertTrue(app.staticTexts["Аккаунт: lena"].exists)
        XCTAssertTrue(app.staticTexts["Сервер: https://quest.example.com"].exists)
        saveScreenshot("account-signed-in")
        app.buttons["Выйти"].tap()
        XCTAssertTrue(app.staticTexts["Выйти из аккаунта?"].waitForExistence(timeout: 3))
        saveScreenshot("account-sign-out")
        // The dialog's «Выйти» is the last of the two.
        let signOut = app.buttons.matching(identifier: "Выйти")
        signOut.element(boundBy: signOut.count - 1).tap()
        XCTAssertTrue(app.buttons["Аккаунт"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Мастер и Маргарита"].waitForExistence(timeout: 6), "back to the phone's books")
    }

    @MainActor
    func testAnExpiredSessionAsksToSignInAgain() {
        let app = launch(["-session", "lena", "-accountFail", "unauthorized"])
        XCTAssertTrue(note(app, "Войди в аккаунт заново").waitForExistence(timeout: 6))
        XCTAssertTrue(app.textFields["Имя"].exists)
        saveScreenshot("account-expired")
        app.buttons["Закрыть"].tap()
        XCTAssertTrue(app.buttons["Аккаунт"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Мастер и Маргарита"].waitForExistence(timeout: 6))
    }

    @MainActor
    func testLargeText() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        openAccount(app)
        XCTAssertTrue(app.textFields["Сервер"].exists)
        saveScreenshot("account-large-text")
    }
}

private extension String {
    func repeated(_ times: Int) -> String {
        String(repeating: self, count: times)
    }
}
