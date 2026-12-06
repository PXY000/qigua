import XCTest

/// 设置页的目录 / 返回逻辑回归测试。
///
/// 之前只做过「直接改导航数组」的验证，绕过了真实的返回按钮；
/// 这个测试点真按钮，覆盖「进 A → 返回 → 进 B → 返回」的完整路径。
final class SettingsNavigationTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-tab", "3"]
        app.launch()
        if !element("row.interpretation").waitForExistence(timeout: 5) {
            print("=== 界面元素树 ===\n\(app.debugDescription)")
            XCTFail("设置目录页没出来")
        }
    }

    /// 按标识取元素，不限定控件类型（Button / ScrollView 都能取到）
    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func back() {
        let button = app.navigationBars.buttons.firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 3), "找不到返回按钮")
        button.tap()
        // 等弹出动画结束再继续，否则下一次点击可能被过渡动画吃掉
        if !element("row.interpretation").waitForExistence(timeout: 3) {
            print("=== 返回之后的界面 ===\n\(app.debugDescription)")
            XCTFail("返回后没回到目录页")
        }
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// 点开某个子页。返回动画刚结束时偶发点不动，这里重试一次。
    private func open(_ row: String, _ detail: String) {
        let rowElement = element(row)
        XCTAssertTrue(rowElement.waitForExistence(timeout: 3), "目录里找不到 \(row)")
        rowElement.tap()
        if element(detail).waitForExistence(timeout: 2.5) { return }
        rowElement.tap()
        if !element(detail).waitForExistence(timeout: 3) {
            print("=== 点了 \(row) 两次之后的界面 ===\n\(app.debugDescription)")
            XCTFail("进入 \(row) 后没看到 \(detail)")
        }
    }

    /// 依次进入四个子页，每次都用返回按钮回到目录
    func testEnterAndReturnEverySubPage() {
        for (row, detail) in [("row.interpretation", "detail.interpretation"),
                              ("row.rules", "detail.rules"),
                              ("row.knowledge", "detail.knowledge"),
                              ("row.about", "detail.about")] {
            open(row, detail)

            back()

            XCTAssertFalse(element(detail).exists,
                           "从 \(row) 返回后子页还在，说明没有真正弹出")
        }
    }

    /// 连续进两次同一个子页，第二次仍应正常
    func testReenterSameSubPage() {
        for _ in 0..<2 {
            open("row.rules", "detail.rules")
            back()
        }
    }

    /// 切到别的页签再回来，应当仍在目录页，而不是停在子页里
    func testTabSwitchKeepsNavigationStateConsistent() {
        open("row.about", "detail.about")
        back()

        app.tabBars.buttons.element(boundBy: 0).tap()   // 起课
        app.tabBars.buttons.element(boundBy: 3).tap()   // 设置
        Thread.sleep(forTimeInterval: 0.6)

        XCTAssertTrue(element("row.about").waitForExistence(timeout: 3),
                      "切页签回来后目录页不见了")
        XCTAssertFalse(element("detail.about").exists,
                       "切页签回来后还停在子页里")
    }
}
