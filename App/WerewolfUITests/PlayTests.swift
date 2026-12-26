import XCTest

/// 本物のモデルで 1 試合を最後まで遊ぶ（先にモデルを端末に入れておく）
nonisolated final class PlayTests: XCTestCase {
    /// モデルがないときは、容量と必須である理由を示し、OK だけを出す（押すと本当に取得が始まるので、押さない）
    @MainActor
    func testDownloadNoticeHasOnlyOK() throws {
        let app = XCUIApplication()
        app.launch()
        let alert = app.alerts.firstMatch
        if !alert.waitForExistence(timeout: 10) {
            XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60), "案内もゲーム開始のボタンも出ない")
            throw XCTSkip("モデルが入っている")
        }
        XCTAssertEqual(alert.buttons.count, 1)
        XCTAssertTrue(alert.buttons["OK"].exists)
        XCTAssertTrue(alert.staticTexts.allElementsBoundByIndex.contains { $0.label.contains("GB") && $0.label.contains("必須") })
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "download-notice"
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// 数 GB を本当に取得するので、TEST_RUNNER_DOWNLOAD=1 を付けて頼んだときだけ動かす
    @MainActor
    func testDownloadToReady() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["DOWNLOAD"] == "1", "取得は頼まれたときだけ")
        let app = XCUIApplication()
        app.launch()
        let ok = app.alerts.buttons["OK"]
        if ok.waitForExistence(timeout: 10) { ok.tap() }
        let ready = app.buttons["start"].waitForExistence(timeout: 2_400)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "download-result"
        shot.lifetime = .keepAlways
        add(shot)
        XCTAssertTrue(ready, "ダウンロードか読み込みが終わらない")
    }

    /// 横に回しても、横のまま開き直しても、縦長のまま
    @MainActor
    func testStaysPortrait() throws {
        let app = XCUIApplication()
        app.launch()
        defer { XCUIDevice.shared.orientation = .portrait }
        let start = app.buttons["start"]
        try XCTSkipUnless(start.waitForExistence(timeout: 60), "この端末向けのモデルが入っていない（シミュレータは Mac のメモリで選ぶ）")
        func check(_ name: String) {
            sleep(2)
            // iPad の座標は端末と一緒に回る。画面が縦のままなら、横長のはずのボタンが縦長に見える
            let window = app.windows.firstMatch.frame
            XCTAssertTrue(window.width < window.height || start.frame.width < start.frame.height, "\(name) \(window) \(start.frame)")
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = name
            shot.lifetime = .keepAlways
            add(shot)
        }
        XCUIDevice.shared.orientation = .landscapeLeft
        check("left")
        XCUIDevice.shared.orientation = .landscapeRight
        check("right")
        app.terminate()
        app.launch()
        XCTAssertTrue(start.waitForExistence(timeout: 60))
        check("launched")
    }

    /// 説明の画面からは、確認なしでタイトルに戻れる。始めたあとは × で確認が出る
    @MainActor
    func testLeavingFromIntroAndFromGame() throws {
        let app = XCUIApplication()
        app.launch()
        let start = app.buttons["start"]
        try XCTSkipUnless(start.waitForExistence(timeout: 60), "この端末向けのモデルが入っていない（シミュレータは Mac のメモリで選ぶ）")
        // タイトルは指で動かしても動かない。名前を入れている間も同じ
        let name = app.textFields["name"]
        func drag() {
            let top = name.frame.minY
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)))
            XCTAssertEqual(name.frame.minY, top, accuracy: 1)
        }
        drag()
        name.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        sleep(1)
        XCTAssertLessThan(name.frame.maxY, app.keyboards.firstMatch.frame.minY)
        drag()
        let title = XCTAttachment(screenshot: app.screenshot())
        title.name = "title"
        title.lifetime = .keepAlways
        add(title)
        name.typeText("\n")
        start.tap()
        XCTAssertTrue(app.buttons["back"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["やめる"].exists)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "intro"
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["back"].tap()
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(app.buttons["back"].waitForExistence(timeout: 10))
        if app.buttons["ask"].waitForExistence(timeout: 2) {
            // 占い師は、話し合いの前に 1 人を占う
            app.buttons["ask"].tap()
            app.buttons.matching(identifier: "target").firstMatch.tap()
            app.buttons["submit"].tap()
            XCTAssertTrue(app.staticTexts["わかった"].waitForExistence(timeout: 5) || app.buttons["submit"].exists)
            app.buttons["submit"].tap()
        } else {
            app.buttons["next"].tap()
        }
        XCTAssertTrue(app.buttons["やめる"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["back"].exists)
        app.buttons["やめる"].tap()
        XCTAssertTrue(app.staticTexts["このゲームをやめますか？"].waitForExistence(timeout: 5))
    }

    /// 最初の自分の番まで進め、行動が横 1 列で、どれを選んでもスクロールなしで決められることを見る
    @MainActor
    func testMyTurnFitsWithoutScrolling() throws {
        let app = XCUIApplication()
        app.launch()
        let start = app.buttons["start"]
        try XCTSkipUnless(start.waitForExistence(timeout: 60), "この端末向けのモデルが入っていない（シミュレータは Mac のメモリで選ぶ）")
        start.tap()
        func shoot(_ name: String) {
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = name
            shot.lifetime = .keepAlways
            add(shot)
        }
        let ask = app.buttons["ask"]
        let deadline = Date.now.addingTimeInterval(240)
        while !(ask.exists && ask.label == "あなたの番です"), Date.now < deadline {
            if ask.exists {
                ask.tap()
                app.buttons.matching(identifier: "target").firstMatch.tap()
                app.buttons["submit"].tap()
                shoot("divined")
                app.buttons["submit"].tap()
            } else if app.buttons["next"].exists {
                app.buttons["next"].tap()
            } else {
                _ = app.buttons["next"].waitForExistence(timeout: 1)
            }
        }
        ask.tap()
        let kinds = app.buttons.matching(identifier: "kind")
        XCTAssertTrue(kinds.firstMatch.waitForExistence(timeout: 5))
        let row = kinds.allElementsBoundByIndex
        XCTAssertEqual(Set(row.map { Int($0.frame.midY) }).count, 1)
        XCTAssertGreaterThan(app.buttons["help"].frame.minX, row.last?.frame.maxX ?? 0)
        app.buttons["help"].tap()
        XCTAssertTrue(app.staticTexts["怪しいと思う人を1人、名指しする"].waitForExistence(timeout: 3))
        sleep(1)
        shoot("help")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).tap()
        XCTAssertTrue(app.staticTexts["怪しいと思う人を1人、名指しする"].waitForNonExistence(timeout: 3))
        for kind in row {
            kind.tap()
            let someone = app.buttons.matching(identifier: "target").firstMatch
            if someone.exists { someone.tap() }
            XCTAssertTrue(app.staticTexts["preview"].waitForExistence(timeout: 3))
            XCTAssertLessThan(app.textFields.firstMatch.frame.maxY, app.buttons["submit"].frame.minY)
            XCTAssertTrue(app.buttons["submit"].isEnabled)
            shoot("kind-\(kind.label)")
        }
    }

    @MainActor
    func testPlayOneGameToTheEnd() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let start = app.buttons["start"]
        try XCTSkipUnless(start.waitForExistence(timeout: 60), "この端末向けのモデルが入っていない（シミュレータは Mac のメモリで選ぶ）")
        start.tap()

        var seen: Set<String> = []
        func shoot(_ name: String) {
            guard seen.insert(name).inserted else { return }
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = name
            shot.lifetime = .keepAlways
            add(shot)
        }
        let deadline = Date.now.addingTimeInterval(1_200)
        var turns = 0
        while Date.now < deadline {
            if app.buttons["finish"].exists {
                shoot("end")
                XCTAssertGreaterThan(turns, 0)
                app.buttons["finish"].tap()
                XCTAssertTrue(start.waitForExistence(timeout: 5))
                return
            }
            if app.buttons["ask"].exists {
                let title = app.buttons["ask"].label
                app.buttons["ask"].tap()
                XCTAssertTrue(app.buttons["submit"].waitForExistence(timeout: 5))
                if title == "あなたの番です" { XCTAssertTrue(app.staticTexts["said"].exists) }
                // 決められないあいだは、次にすることが必ず出ている
                XCTAssertFalse(app.buttons["submit"].isEnabled)
                XCTAssertTrue(app.descendants(matching: .any)["guide"].exists)
                shoot("choose-\(title)")
                let kinds = app.buttons.matching(identifier: "kind")
                if kinds.count > 0 { kinds.element(boundBy: turns % kinds.count).tap() }
                let target = app.buttons.matching(identifier: "target").firstMatch
                if target.exists { target.tap() }
                XCTAssertTrue(app.buttons["submit"].isEnabled)
                XCTAssertFalse(app.descendants(matching: .any)["guide"].exists)
                shoot("ask-\(title)")
                app.buttons["submit"].tap()
                if app.staticTexts["わかった"].exists || app.buttons["わかった"].exists {
                    shoot("divined")
                    app.buttons["submit"].tap()
                }
                turns += 1
            } else if app.buttons["next"].exists {
                shoot("scene-\(seen.count)")
                app.buttons["next"].tap()
            } else {
                _ = app.buttons["next"].waitForExistence(timeout: 1)
            }
        }
        XCTFail("時間内に終わらなかった")
    }
}
