import XCTest

/// 命盘页的回归测试：没生辰时引导录入，有生辰时出盘。
final class ChartTabTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// 页签切到命盘，没有生辰时给的是「录入生辰」
    func testEmptyStateInvitesBirthInput() {
        app.launchArguments = ["-tab", "2", "-clearbirth"]
        app.launch()

        XCTAssertTrue(element("chart.enterBirth").waitForExistence(timeout: 6),
                      "没有生辰时命盘页没有给出录入入口")
        XCTAssertFalse(element("chart.board").exists, "没生辰却排出了命盘")
    }

    /// 有生辰时直接出盘，并且起课页的解读能带上命卦相参
    func testChartAndReadingShareNatal() {
        app.launchArguments = ["-tab", "2", "-seedbirth", "-date", "2026-10-04 14:50"]
        app.launch()

        XCTAssertTrue(element("chart.board").waitForExistence(timeout: 6),
                      "有生辰却排不出命盘")

        // 起课页起一课，解读区应当出现命卦相参卡
        app.tabBars.buttons.element(boundBy: 0).tap()
        element("cast.mode").waitForExistence(timeout: 3)
        element("cast.cast").tap()

        XCTAssertTrue(element("reading.conclusion").waitForExistence(timeout: 12),
                      "起课后没出现结论卡")
        XCTAssertTrue(element("reading.ziwei").waitForExistence(timeout: 6),
                      "录了生辰，解读里却没有命卦相参")
        XCTAssertTrue(element("reading.timing").waitForExistence(timeout: 6),
                      "解读里没有应期卡")
    }
}
