import XCTest

final class DaymarkUITests: XCTestCase {
    @MainActor func testEditorCancellationAndHapticPreference() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 15))
        app.buttons["add-day"].tap()
        let date = app.buttons["date-select"]
        XCTAssertTrue(date.waitForExistence(timeout: 5))
        let originalDate = date.label
        date.tap()
        XCTAssertTrue(app.buttons["date-cancel"].waitForExistence(timeout: 5))
        app.pickerWheels.firstMatch.swipeUp()
        capture("23-date-selection")
        app.buttons["date-cancel"].tap()
        XCTAssertEqual(date.label, originalDate)
        app.textFields["day-name"].tap()
        app.textFields["day-name"].typeText("未保存的日子\n")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.48))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.48)))
        XCTAssertTrue(app.buttons["继续编辑"].waitForExistence(timeout: 5))
        capture("24-unsaved-changes")
        app.buttons["继续编辑"].tap()
        XCTAssertEqual(app.textFields["day-name"].value as? String, "未保存的日子")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.48))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.48)))
        XCTAssertTrue(app.buttons["放弃修改"].waitForExistence(timeout: 5))
        app.buttons["放弃修改"].tap()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["day-未保存的日子"].exists)
        app.buttons["add-day"].tap()
        XCTAssertTrue(app.buttons["date-select"].waitForExistence(timeout: 5))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.48))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.48)))
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 5))
        app.buttons["open-sidebar"].tap()
        app.buttons.matching(identifier: "sidebar-profile").firstMatch.tap()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.45)).tap()
        let haptics = app.switches["haptic-feedback"]
        XCTAssertTrue(haptics.waitForExistence(timeout: 5))
        let original = haptics.value as? String
        haptics.tap()
        let changed = haptics.value as? String
        XCTAssertNotEqual(changed, original)
        app.terminate(); app.launch()
        app.buttons["open-sidebar"].tap()
        app.buttons.matching(identifier: "sidebar-profile").firstMatch.tap()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.45)).tap()
        XCTAssertTrue(haptics.waitForExistence(timeout: 5))
        XCTAssertEqual(haptics.value as? String, changed)
        haptics.tap()
    }
    @MainActor func testDaysAndScreenshots() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 15))
        capture("01-home-empty")
        app.buttons["add-day"].tap()
        XCTAssertTrue(app.textFields["day-name"].waitForExistence(timeout: 5))
        capture("02-add-form")
        app.buttons["save-day"].tap()
        XCTAssertTrue(app.textFields["day-name"].exists)
        capture("03-name-validation")
        app.buttons["kind-record"].tap()
        XCTAssertEqual(app.buttons["kind-record"].value as? String, "已选择")
        app.textFields["day-name"].tap()
        app.textFields["day-name"].typeText("开始跑步\n")
        app.buttons["edit-style"].tap()
        XCTAssertTrue(app.buttons["theme-retro"].waitForExistence(timeout: 5))
        for theme in ["classic", "retro", "minimal", "solid", "custom"] {
            app.buttons["theme-" + theme].tap()
            capture("04-style-" + theme)
        }
        app.buttons["theme-minimal"].tap()
        app.buttons["save-day"].tap()
        XCTAssertTrue(app.buttons["day-开始跑步"].waitForExistence(timeout: 5))
        capture("05-home-record")
        app.buttons["day-开始跑步"].tap()
        XCTAssertTrue(app.buttons["create-chapter"].waitForExistence(timeout: 5))
        capture("06-detail")
        app.buttons["create-chapter"].tap()
        XCTAssertTrue(app.buttons["save-day"].waitForExistence(timeout: 5))
        app.buttons["save-day"].tap()
        XCTAssertTrue(app.staticTexts["子日历_1"].waitForExistence(timeout: 5))
        capture("07-chapters")
        app.staticTexts["子日历_1"].tap()
        XCTAssertTrue(app.buttons["save-chapter"].waitForExistence(timeout: 5))
        capture("08-chapter-editor")
        app.buttons["back"].tap(); app.buttons["back"].tap()
        app.buttons["organize"].tap()
        XCTAssertTrue(app.buttons["organize-done"].waitForExistence(timeout: 5))
        capture("09-organize")
        app.buttons["organize-done"].tap()
        app.terminate(); app.launch()
        app.buttons["day-开始跑步"].tap()
        XCTAssertTrue(app.staticTexts["子日历_1"].waitForExistence(timeout: 5))
        capture("17-relaunch-persistence")
    }
    @MainActor func testSettingsAndScreenshots() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        XCTAssertTrue(app.buttons["open-sidebar"].waitForExistence(timeout: 15))
        app.buttons["open-sidebar"].tap()
        XCTAssertTrue(app.buttons["sidebar-about"].waitForExistence(timeout: 5))
        capture("10-sidebar")
        app.buttons.matching(identifier: "sidebar-profile").firstMatch.tap()
        // Closing the shifted card is a normal tap on its exposed edge.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.45)).tap()
        XCTAssertTrue(app.buttons["edit-profile-name"].waitForExistence(timeout: 5))
        capture("11-profile")
        app.buttons["edit-profile-name"].tap()
        XCTAssertTrue(app.textFields["profile-name"].waitForExistence(timeout: 5))
        capture("12-profile-edit")
        XCTAssertTrue(app.buttons["save-profile-name"].isEnabled)
        app.buttons["save-profile-name"].tap()
        XCTAssertTrue(app.textFields["profile-name"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["open-sidebar"].isHittable)
        app.buttons["open-sidebar"].tap()
        capture("12b-sidebar-from-profile")
        XCTAssertTrue(app.buttons["sidebar-language"].isHittable)
        app.buttons["sidebar-language"].tap()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.45)).tap()
        XCTAssertTrue(app.buttons["language-en"].waitForExistence(timeout: 5))
        app.buttons["language-en"].tap()
        XCTAssertTrue(app.staticTexts["Choose language"].waitForExistence(timeout: 5))
        capture("13-language-english")
        app.buttons["language-zh"].tap()
        app.buttons["open-sidebar"].tap(); app.buttons["sidebar-about"].tap()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.45)).tap()
        XCTAssertTrue(app.buttons["about-widgets"].waitForExistence(timeout: 5))
        capture("14-about")
        app.buttons["about-widgets"].tap()
        capture("15-widget-guide")
        app.buttons["back"].tap(); app.buttons["about-backup"].tap()
        XCTAssertTrue(app.buttons["export-backup"].waitForExistence(timeout: 5))
        capture("16-backup")
    }
    @MainActor func testVisualHierarchyAndLongNames() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        let longName = "给未来的自己留下一段值得记住的时光"
        for name in ["每天阅读", "下一次旅行", longName] {
            app.buttons["add-day"].tap()
            XCTAssertTrue(app.textFields["day-name"].waitForExistence(timeout: 5))
            if name != "下一次旅行" { app.buttons["kind-record"].tap() }
            app.textFields["day-name"].tap()
            app.textFields["day-name"].typeText(name + "\n")
            app.buttons["save-day"].tap()
            XCTAssertTrue(app.buttons["day-" + name].waitForExistence(timeout: 5))
        }
        app.buttons["day-下一次旅行"].swipeLeft()
        XCTAssertTrue(app.buttons["置顶"].waitForExistence(timeout: 5))
        app.buttons["置顶"].tap()
        capture("18-home-populated-pinned")
        app.buttons["day-" + longName].tap()
        XCTAssertTrue(app.buttons["edit-day"].waitForExistence(timeout: 5))
        capture("19-long-title-detail")
        app.buttons["back"].tap()
        app.terminate()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"]
        app.launch()
        XCTAssertTrue(app.buttons["day-" + longName].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["day-" + longName].label.contains("已经"))
        capture("20-home-accessibility-text")
        app.buttons["day-" + longName].tap()
        XCTAssertTrue(app.buttons["edit-day"].waitForExistence(timeout: 5))
        app.buttons["edit-day"].tap()
        app.buttons["edit-style"].tap()
        XCTAssertTrue(app.buttons["theme-custom"].waitForExistence(timeout: 5))
        capture("21-style-accessibility-text")
        app.terminate()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
    }
    @MainActor private func capture(_ name: String) {
        // Snapshot after the longest app transition (480 ms) settles.
        Thread.sleep(forTimeInterval: 0.6)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways
        add(attachment)
    }
}
