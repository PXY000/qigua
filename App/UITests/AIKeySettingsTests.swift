import XCTest

/// 「解读来源」这一页的两件事：
/// 1. Key 能看一眼确认有没有拷错；
/// 2. 每个服务商的 Key 各存各的，切过去不会把上一家的 Key 接着用。
final class AIKeySettingsTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-tab", "3", "-settings", "interpretation"]
        app.launch()
        if !element("settings.apiKey").waitForExistence(timeout: 5) {
            print("=== 界面元素树 ===\n\(app.debugDescription)")
            XCTFail("没有直接进到「解读来源」")
        }
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// 眼睛按钮：点一下能在明文和密文之间来回切
    func testKeyCanBeRevealed() throws {
        let secure = app.secureTextFields["settings.apiKey"]
        XCTAssertTrue(secure.waitForExistence(timeout: 3), "默认应该是密文输入框")

        secure.tap()
        secure.typeText("sk-ui-test")

        let toggle = element("settings.toggleKey")
        XCTAssertTrue(toggle.waitForExistence(timeout: 2), "找不到显示/隐藏 Key 的按钮")
        toggle.tap()

        let plain = app.textFields["settings.apiKey"]
        XCTAssertTrue(plain.waitForExistence(timeout: 3), "点了眼睛之后没有变成明文输入框")
        let shown = plain.value as? String ?? ""
        XCTAssertTrue(shown.contains("sk-ui-test"), "明文里看到的不是刚输入的内容：\(shown)")

        toggle.tap()
        XCTAssertTrue(app.secureTextFields["settings.apiKey"].waitForExistence(timeout: 3),
                      "再点一下应该切回密文")
    }

    /// 换服务商时，不能把上一家的 Key 留在框里
    func testSwitchingProviderDoesNotCarryTheOldKey() throws {
        let secure = app.secureTextFields["settings.apiKey"]
        secure.tap()
        secure.typeText("sk-openai-only")

        let picker = element("settings.provider")
        XCTAssertTrue(picker.waitForExistence(timeout: 3), "找不到服务商选择器")
        picker.tap()

        let other = app.buttons["DeepSeek"].firstMatch
        XCTAssertTrue(other.waitForExistence(timeout: 3), "选单里没有 DeepSeek")
        other.tap()

        let field = app.secureTextFields["settings.apiKey"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        let value = field.value as? String ?? ""
        XCTAssertFalse(value.contains("sk-openai-only"),
                       "切到 DeepSeek 之后还留着 OpenAI 的 Key")
    }
}
