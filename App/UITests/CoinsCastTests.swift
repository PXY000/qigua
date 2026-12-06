import XCTest

/// 手动摇卦的端到端回归：摇满六爻 → 自动落卦出结论 → 卦例里留下「手摇」记录。
///
/// 覆盖的是最容易悄悄坏掉的地方：铜钱动画与 `tossing` 闸门、六爻摇满后自动落卦、
/// 摇卦结果写进存档。算法本身由 QiguaCore 的单元测试保证，这里只管界面串起来没串错。
final class CoinsCastTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-tab", "0", "-mode", "coins"]
        app.launch()
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func tossOnce(_ toss: XCUIElement) {
        let enabled = expectation(for: NSPredicate(format: "isEnabled == true"),
                                  evaluatedWith: toss)
        XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: 5), .completed,
                       "摇卦按钮一直没能再摇")
        toss.tap()
        // 一次摇动约 0.46 秒，等它落定再摇下一爻
        Thread.sleep(forTimeInterval: 0.65)
    }

    func testSixTossesSettleIntoReadingAndRecord() {
        let toss = element("cast.toss")
        XCTAssertTrue(toss.waitForExistence(timeout: 5), "摇卦盘没出来")

        for _ in 0..<6 { tossOnce(toss) }

        // 六爻摇满后自动落卦：先走三宫动画，再出结论卡
        XCTAssertTrue(element("reading.conclusion").waitForExistence(timeout: 15),
                      "摇满六爻后没出结论")

        // 卦例页应当留下这一课，并标「手摇」
        app.tabBars.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(app.staticTexts["手摇"].waitForExistence(timeout: 5),
                      "卦例里没有手摇这一课")
    }

    /// 摇两爻再撤销，应当回到只摇了一爻，且不落卦
    func testUndoTossGoesBackOneLine() {
        let toss = element("cast.toss")
        XCTAssertTrue(toss.waitForExistence(timeout: 5), "摇卦盘没出来")

        for _ in 0..<2 { tossOnce(toss) }
        XCTAssertTrue(toss.label.contains("第三爻"),
                      "摇到两爻时按钮文案不对：\(toss.label)")

        element("cast.undo").tap()
        Thread.sleep(forTimeInterval: 0.4)
        XCTAssertTrue(toss.label.contains("第二爻"),
                      "撤销一爻之后没有回到第二爻：\(toss.label)")
        XCTAssertFalse(element("reading.conclusion").exists, "只摇了一爻就落卦了")
    }
}
