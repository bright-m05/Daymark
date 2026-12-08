import XCTest

final class DaymarkUITests: XCTestCase {
    @MainActor func testEditorCancellationAndHapticPreference() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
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
        let nameError = app.staticTexts["day-name-error"]
        app.buttons["save-day"].tap()
        XCTAssertTrue(nameError.waitForExistence(timeout: 5))
        dismissKeyboardTutorial(in: app)
        app.buttons["save-day"].tap()
        XCTAssertTrue(nameError.exists)
        app.textFields["day-name"].tap(); dismissKeyboardTutorial(in: app)
        app.textFields["day-name"].typeText("未保存的日子\n")
        XCTAssertTrue(nameError.waitForNonExistence(timeout: 5))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.24, dy: 0.22))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.90, dy: 0.24)))
        XCTAssertTrue(app.buttons["继续编辑"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.alerts.firstMatch.exists)
        XCTAssertEqual(app.alerts.buttons["继续编辑"].frame.midY, app.alerts.buttons["放弃修改"].frame.midY, accuracy: 3)
        capture("24-unsaved-changes")
        app.buttons["继续编辑"].tap()
        XCTAssertEqual(app.textFields["day-name"].value as? String, "未保存的日子")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.24, dy: 0.22))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.90, dy: 0.24)))
        XCTAssertTrue(app.buttons["放弃修改"].waitForExistence(timeout: 5))
        app.buttons["放弃修改"].tap()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["day-未保存的日子"].exists)
        app.buttons["add-day"].tap()
        XCTAssertTrue(app.buttons["date-select"].waitForExistence(timeout: 5))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.24, dy: 0.22))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.90, dy: 0.24)))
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
        app.terminate(); app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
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
        app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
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
        app.textFields["day-name"].tap(); dismissKeyboardTutorial(in: app)
        app.textFields["day-name"].typeText("开始跑步\n")
        app.buttons["edit-style"].tap()
        XCTAssertTrue(app.buttons["theme-retro"].waitForExistence(timeout: 5))
        for theme in ["classic", "retro", "minimal", "solid", "custom"] {
            app.buttons["theme-" + theme].tap()
            XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "text-color").firstMatch.waitForExistence(timeout: 5))
            capture("04-style-" + theme)
        }
        app.buttons["theme-minimal"].tap()
        app.buttons["save-day"].tap()
        XCTAssertTrue(app.buttons["day-开始跑步"].waitForExistence(timeout: 5))
        capture("05-home-record")
        selectFilter("countdown", in: app)
        XCTAssertTrue(app.staticTexts["还没有这类日子"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["add-day"].isEnabled)
        capture("26-filter-empty")
        selectFilter("all", in: app)
        app.buttons["day-开始跑步"].tap()
        XCTAssertTrue(app.buttons["create-chapter"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["set-default-widget"].exists)
        XCTAssertTrue(app.staticTexts["点击上方，创建第一个子日历"].exists)
        capture("06-detail")
        app.buttons["edit-day"].tap()
        XCTAssertTrue(app.buttons["save-day"].waitForExistence(timeout: 5))
        capture("52-edit-day")
        app.buttons["back"].tap()
        XCTAssertTrue(app.buttons["create-chapter"].waitForExistence(timeout: 5))
        app.buttons["create-chapter"].tap()
        XCTAssertTrue(app.buttons["save-day"].waitForExistence(timeout: 5))
        app.buttons["save-day"].tap()
        XCTAssertTrue(app.staticTexts["子日历_1"].waitForExistence(timeout: 5))
        capture("07-chapters")
        app.staticTexts["子日历_1"].tap()
        XCTAssertTrue(app.buttons["save-chapter"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["edit-chapter"].exists)
        capture("08-chapter-editor")
        XCTAssertEqual(app.buttons.matching(identifier: "back").count, 1,
                       "Only the current editor may expose a back action")
        app.buttons["back"].tap()
        XCTAssertTrue(app.buttons["save-chapter"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["edit-day"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "back").count, 1,
                       "The dismissed editor must leave the accessibility tree")
        app.buttons["back"].tap()
        XCTAssertTrue(app.buttons["organize"].waitForExistence(timeout: 5))
        app.buttons["organize"].tap()
        XCTAssertTrue(app.buttons["organize-done"].waitForExistence(timeout: 5))
        capture("09-organize")
        app.buttons["organize-done"].tap()
        app.terminate(); app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
        app.buttons["day-开始跑步"].tap()
        XCTAssertTrue(app.staticTexts["子日历_1"].waitForExistence(timeout: 5))
        capture("17-relaunch-persistence")
    }
    @MainActor func testSettingsAndScreenshots() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launchArguments += ["-update-test-current"]; app.launch()
        // A fresh simulator may show keyboard onboarding. Handle it on an
        // ordinary field before opening a native Alert, so XCTest does not
        // dismiss that Alert as an interruption while tapping Continue.
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 15))
        app.buttons["add-day"].tap()
        XCTAssertTrue(app.textFields["day-name"].waitForExistence(timeout: 5))
        app.textFields["day-name"].tap()
        dismissKeyboardTutorial(in: app)
        app.buttons["back"].tap()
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
        XCTAssertTrue(app.buttons["check-updates"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["about-widgets"].exists)
        capture("14-about")
        app.buttons["check-updates"].tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 25))
        XCTAssertTrue(app.alerts.staticTexts["已是最新版本"].exists)
        capture("51-about-update-check")
        app.alerts.buttons["知道了"].tap()
        app.buttons["open-sidebar"].tap(); app.buttons["sidebar-widgets"].tap()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.45)).tap()
        XCTAssertTrue(app.buttons["add-widget-profile"].waitForExistence(timeout: 5))
        capture("15-widget-guide")
        app.buttons["open-sidebar"].tap(); app.buttons["sidebar-profile"].tap()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.45)).tap()
        XCTAssertTrue(app.buttons["profile-sync"].waitForExistence(timeout: 5))
        app.buttons["profile-sync"].tap()
        XCTAssertTrue(app.buttons["export-backup"].waitForExistence(timeout: 5))
        capture("16-backup")
    }
    @MainActor func testVisualHierarchyAndLongNames() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
        let longName = "给未来的自己留下一段值得记住的时光"
        for name in ["每天阅读", "下一次旅行", longName] {
            app.buttons["add-day"].tap()
            XCTAssertTrue(app.textFields["day-name"].waitForExistence(timeout: 5))
            if name != "下一次旅行" { app.buttons["kind-record"].tap() }
            app.textFields["day-name"].tap(); dismissKeyboardTutorial(in: app)
            app.textFields["day-name"].typeText(name + "\n")
            app.buttons["save-day"].tap()
            XCTAssertTrue(app.buttons["day-" + name].waitForExistence(timeout: 5))
        }
        for _ in 0..<4 where !app.buttons["focus-day"].exists {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)))
        }
        let homeTree = XCTAttachment(string: app.debugDescription); homeTree.name = "home-focus-accessibility"; homeTree.lifetime = .keepAlways; add(homeTree)
        XCTAssertTrue(app.buttons["focus-day"].waitForExistence(timeout: 5))
        selectFilter("record", in: app)
        XCTAssertTrue(app.buttons["day-下一次旅行"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["day-每天阅读"].exists)
        capture("25-record-filter")
        selectFilter("countdown", in: app)
        XCTAssertTrue(app.buttons["day-下一次旅行"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["day-每天阅读"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["focus-day"].label.contains("下一次旅行"))
        app.buttons["focus-day"].tap()
        XCTAssertTrue(app.buttons["save-day"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["edit-day"].exists)
        XCTAssertEqual(app.textFields["day-name"].value as? String, "下一次旅行")
        XCTAssertTrue(app.buttons["back"].label.contains("Daymark"))
        capture("countdown-direct-editor")
        app.buttons["back"].tap()
        selectFilter("all", in: app)
        app.buttons["day-下一次旅行"].tap()
        XCTAssertTrue(app.buttons["save-day"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["edit-day"].exists)
        app.buttons["save-day"].tap()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 5))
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
        app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
        XCTAssertTrue(app.buttons["day-" + longName].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["day-" + longName].label.contains("已经"))
        if !app.buttons["day-" + longName].isHittable { app.swipeUp() }
        app.buttons["day-" + longName].tap()
        XCTAssertTrue(app.buttons["edit-day"].waitForExistence(timeout: 5))
        app.buttons["edit-day"].tap()
        app.buttons["edit-style"].tap()
        for _ in 0..<4 where !app.buttons["theme-custom"].exists { app.swipeUp() }
        XCTAssertTrue(app.buttons["theme-custom"].waitForExistence(timeout: 5))
        app.terminate()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
    }
    @MainActor func testLongPreciseEditorDraftAndScreenshots() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 15))
        app.buttons["add-day"].tap()
        let name = "给未来的自己留下一段值得记住的时光"
        let field = app.textFields["day-name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap(); dismissKeyboardTutorial(in: app); field.typeText(name + "\n")
        app.buttons["kind-record"].tap()
        let precise = app.switches["precise-time"]
        XCTAssertTrue(precise.waitForExistence(timeout: 5))
        for _ in 0..<3 where !precise.isHittable { app.swipeUp() }
        XCTAssertTrue(precise.isHittable)
        precise.tap()
        XCTAssertEqual(precise.value as? String, "1")
        let time = app.buttons["time-select"]
        for _ in 0..<3 where !time.isHittable { app.swipeUp() }
        XCTAssertTrue(time.isHittable)
        time.tap()
        XCTAssertTrue(app.buttons["date-cancel"].waitForExistence(timeout: 5))
        capture("27-editor-time-sheet")
        app.buttons["date-cancel"].tap()
        for _ in 0..<3 where !app.buttons["edit-style"].isHittable { app.swipeDown() }
        let preview = app.descendants(matching: .any).matching(identifier: "toggle-precision").firstMatch
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        let previewHeight = preview.frame.height
        preview.tap()
        XCTAssertEqual(preview.frame.height, previewHeight, accuracy: 1,
                       "Switching time format must keep the preview height fixed")
        capture("28-editor-long-precise-info")
        app.buttons["edit-style"].tap()
        XCTAssertTrue(app.buttons["theme-retro"].waitForExistence(timeout: 5))
        app.buttons["theme-retro"].tap()
        capture("29-editor-long-precise-style")
        let cardBeforeTab = preview.label
        app.buttons["edit-info"].tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertEqual(preview.label, cardBeforeTab, "Changing editor tabs must not toggle the preview's precision")
        app.buttons["edit-style"].tap()
        XCTAssertTrue(app.buttons["theme-retro"].waitForExistence(timeout: 5))
        XCTAssertEqual(preview.label, cardBeforeTab)
        app.buttons["edit-info"].tap()
        XCTAssertEqual(field.value as? String, name)
        XCTAssertEqual(precise.value as? String, "1")
        // Discard through the real editor confirmation, leaving no sample record.
        app.buttons["back"].tap()
        XCTAssertTrue(app.buttons["放弃修改"].waitForExistence(timeout: 5))
        app.buttons["放弃修改"].tap()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 5))
    }

    @MainActor func testNativeSharedCalendarAcceptanceGallery() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-design-acceptance", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
        let states = ["record-128", "countdown-24", "today", "zero", "precise"]
        let cases = ["regular", "compact", "widget"].flatMap { density in states.map { density + "-" + $0 } }
            + ["classic", "retro", "minimal", "solid", "custom"].map { "widget-theme-" + $0 }
            + ["widget-precise-two-digit-hour"]
        for (index, name) in cases.enumerated() {
            let marker = app.staticTexts["acceptance-case"]
            XCTAssertTrue(marker.waitForExistence(timeout: 10))
            let expected = NSPredicate(format: "label == %@", name)
            expectation(for: expected, evaluatedWith: marker)
            waitForExpectations(timeout: 5)
            XCTAssertTrue(app.otherElements["calendar-book"].exists)
            // These attachments show the production SwiftUI renderer in the app,
            // not WidgetKit installation, extension timelines, or system tinting.
            capture("native-shared-" + name)
            if index < cases.count - 1 { app.buttons["acceptance-next"].tap() }
        }
        XCTAssertFalse(app.buttons["acceptance-next"].isEnabled)
    }

    @MainActor func testWidgetConfigurationAndScreenshots() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 15))
        // Create through the actual editor: exact-time data is required to test the toggle.
        let eventName = "晨间跑步"
        app.buttons["add-day"].tap()
        let eventField = app.textFields["day-name"]
        XCTAssertTrue(eventField.waitForExistence(timeout: 5))
        eventField.tap(); dismissKeyboardTutorial(in: app); eventField.typeText(eventName + "\n")
        let precise = app.switches["precise-time"]
        for _ in 0..<4 where !precise.isHittable { app.swipeUp() }
        XCTAssertTrue(precise.isHittable)
        precise.tap()
        XCTAssertEqual(precise.value as? String, "1")
        app.buttons["save-day"].tap()
        XCTAssertTrue(app.buttons["day-" + eventName].waitForExistence(timeout: 5))

        func openConfigurations() {
            app.buttons["open-sidebar"].tap()
            XCTAssertTrue(app.buttons["sidebar-widgets"].waitForExistence(timeout: 5))
            app.buttons["sidebar-widgets"].tap()
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.45)).tap()
            XCTAssertTrue(app.buttons["add-widget-profile"].waitForExistence(timeout: 5))
        }
        func reveal(_ element: XCUIElement) {
            for _ in 0..<6 where !element.isHittable { app.swipeUp() }
            XCTAssertTrue(element.isHittable)
        }
        openConfigurations()
        capture("30-sharing-guide")
        let addProfile = app.buttons["add-widget-profile"]
        reveal(addProfile)
        capture("31-sharing-status-and-configurations")
        addProfile.tap()
        let field = app.textFields["widget-profile-name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        capture("32-widget-configuration-create")
        let dayPicker = app.buttons["widget-profile-day"]
        reveal(dayPicker)
        dayPicker.tap()
        let dayChoice = app.buttons[eventName]
        XCTAssertTrue(dayChoice.waitForExistence(timeout: 5))
        capture("33-widget-configuration-day-picker")
        dayChoice.tap()
        let detailed = app.switches["widget-profile-detailed"]
        reveal(detailed)
        XCTAssertTrue(detailed.isEnabled)
        XCTAssertEqual(detailed.value as? String, "1", "New exact-time widget configuration defaults to full time")
        let originalName = try XCTUnwrap(field.value as? String)
        capture("34-widget-configuration-precise")
        app.buttons["save-widget-profile"].tap()
        let saved = app.buttons["widget-profile-" + originalName]
        XCTAssertTrue(saved.waitForExistence(timeout: 5))
        reveal(saved)
        capture("35-widget-configuration-saved")
        saved.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertEqual(field.value as? String, originalName)
        XCTAssertTrue((dayPicker.label + " " + (dayPicker.value as? String ?? "")).contains(eventName))
        XCTAssertEqual(detailed.value as? String, "1")
        field.tap(); dismissKeyboardTutorial(in: app); field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: originalName.count) + "我的跑步日历")
        let editedName = try XCTUnwrap(field.value as? String)
        XCTAssertNotEqual(editedName, originalName)
        XCUIDevice.shared.system.open(try XCTUnwrap(URL(string: "daymark://widgets")))
        XCTAssertTrue(app.buttons["继续编辑"].waitForExistence(timeout: 5))
        app.buttons["继续编辑"].tap()
        XCTAssertEqual(field.value as? String, editedName)
        app.buttons.matching(NSPredicate(format: "identifier == %@ AND label == %@", "back", "小组件")).firstMatch.tap()
        XCTAssertTrue(app.buttons["继续编辑"].waitForExistence(timeout: 5))
        app.buttons["继续编辑"].tap()
        XCTAssertEqual(field.value as? String, editedName)
        // A real scroll dismisses the keyboard, exposing the full-time control.
        app.swipeUp()
        reveal(detailed)
        detailed.tap()
        XCTAssertEqual(detailed.value as? String, "0")
        capture("36-widget-configuration-edit")
        app.buttons["save-widget-profile"].tap()
        let edited = app.buttons["widget-profile-" + editedName]
        XCTAssertTrue(edited.waitForExistence(timeout: 5))
        XCTAssertFalse(saved.exists)
        // Relaunch proves the configuration was persisted, not just locally displayed.
        app.terminate(); app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
        XCTAssertTrue(app.buttons["open-sidebar"].waitForExistence(timeout: 15))
        openConfigurations()
        reveal(edited)
        edited.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertEqual(field.value as? String, editedName)
        XCTAssertTrue((dayPicker.label + " " + (dayPicker.value as? String ?? "")).contains(eventName))
        XCTAssertEqual(detailed.value as? String, "0")
        capture("37-widget-configuration-relaunch")
        app.buttons.matching(NSPredicate(format: "identifier == %@ AND label == %@", "back", "小组件")).firstMatch.tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 5), "Returning must dismiss the configuration sheet")
        let connection = app.buttons["widget-connection-details"]
        reveal(connection)
        connection.tap()
        XCTAssertTrue(app.staticTexts["widget-connection-revision"].waitForExistence(timeout: 5))
        app.swipeUp()
        capture("38-sharing-connection-details")
    }

    /// Real systemSmall WidgetKit installation, independent of the in-app gallery.
    /// Uses only public XCTest UI interaction; system UI drift is reported as skip.
    @MainActor func testWidgetKitHomeScreenInstallationAndScreenshot() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        var completed = false
        defer {
            if !completed { capture("widgetkit-install-incomplete") }
            let tree = XCTAttachment(string: springboard.debugDescription)
            tree.name = "widgetkit-springboard-accessibility-tree"
            tree.lifetime = .keepAlways
            add(tree)
            XCUIDevice.shared.press(.home)
        }
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 15))
        let name = "开始阅读"
        if !app.buttons["day-" + name].exists {
            app.buttons["add-day"].tap()
            let field = app.textFields["day-name"]
            XCTAssertTrue(field.waitForExistence(timeout: 5))
            field.tap(); dismissKeyboardTutorial(in: app); field.typeText(name + "\n")
            let exactTime = app.switches["precise-time"]
            for _ in 0..<4 where !exactTime.isHittable { app.swipeUp() }
            if exactTime.value as? String == "0" { exactTime.tap() }
            app.buttons["save-day"].tap()
            XCTAssertTrue(app.buttons["day-" + name].waitForExistence(timeout: 5), "Widget data must save successfully")
        }
        app.buttons["open-sidebar"].tap()
        XCTAssertTrue(app.buttons["sidebar-widgets"].waitForExistence(timeout: 5))
        app.buttons["sidebar-widgets"].tap()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.45)).tap()
        let defaultWidget = app.buttons["default-widget-day"]
        XCTAssertTrue(defaultWidget.waitForExistence(timeout: 5))
        for _ in 0..<3 where !defaultWidget.isHittable { app.swipeUp() }
        defaultWidget.tap()
        let defaultChoice = app.buttons[name].firstMatch
        XCTAssertTrue(defaultChoice.waitForExistence(timeout: 5))
        defaultChoice.tap()
        capture("47-widget-default-day")
        XCUIDevice.shared.press(.home)

        func systemButton(_ labels: [String]) -> XCUIElement? {
            for label in labels {
                let button = springboard.buttons[label].firstMatch
                if button.waitForExistence(timeout: 1), button.isHittable { return button }
            }
            return nil
        }
        let icon = springboard.icons["Daymark"].firstMatch
        let visibleIcon = NSPredicate { _, _ in
            guard icon.exists else { return false }
            let frame = icon.frame
            return !frame.isEmpty && !frame.isNull && !frame.isInfinite && springboard.frame.contains(CGPoint(x: frame.midX, y: frame.midY))
        }
        var foundIcon = false
        for attempt in 0..<4 {
            let wait = XCTNSPredicateExpectation(predicate: visibleIcon, object: nil)
            if XCTWaiter.wait(for: [wait], timeout: 4) == .completed { foundIcon = true; break }
            if attempt < 3 { springboard.swipeLeft() }
        }
        guard foundIcon else {
            throw XCTSkip("SpringBoard layout unsupported: no visible Daymark app icon after three Home Screen pages; see screenshot/tree")
        }
        icon.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 2)
        guard let editHome = systemButton(["Edit Home Screen", "编辑主屏幕"]) else {
            throw XCTSkip("SpringBoard context menu has no recognized Edit Home Screen action; see screenshot/tree")
        }
        editHome.tap()
        var addWidget = systemButton(["Add Widget", "Add Widgets", "添加小组件", "添加小部件"])
        if addWidget == nil, let edit = systemButton(["Edit", "编辑"]) {
            edit.tap()
            addWidget = systemButton(["Add Widget", "Add Widgets", "添加小组件", "添加小部件"])
        }
        // Older Home Screen versions expose the picker as a plus/Add button.
        if addWidget == nil { addWidget = systemButton(["Add", "添加", "plus"]) }
        guard let addWidget else {
            throw XCTSkip("SpringBoard editing controls have no recognized widget-picker entry; see screenshot/tree")
        }
        addWidget.tap()
        let search = springboard.searchFields.firstMatch
        guard search.waitForExistence(timeout: 5) else {
            throw XCTSkip("System widget picker search field is not exposed by this iOS version; see screenshot/tree")
        }
        search.tap(); search.typeText("Daymark")
        capture("widgetkit-search-results")
        let resultCell = springboard.cells["Daymark"].firstMatch
        XCTAssertTrue(resultCell.waitForExistence(timeout: 10), "Daymark extension must be registered in the real widget picker")
        // SpringBoard exposes the label through a remote view; its text reports no
        // hit point. Use the actual result cell bounds supplied by accessibility.
        let resultFrame = resultCell.frame
        XCTAssertFalse(resultFrame.isEmpty)
        resultCell.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        capture("widgetkit-system-picker")
        // Daymark supports only systemSmall, so the initial page is the small widget.
        guard let install = systemButton([" Add Widget", "Add Widget", "添加小组件", "添加小部件"]) else {
            XCTFail("Daymark was found, but its widget could not be added; see screenshot/tree")
            return
        }
        install.tap()
        if let done = systemButton(["Done", "完成"]) { done.tap() }
        else { XCUIDevice.shared.press(.home) }
        XCTAssertTrue(install.waitForNonExistence(timeout: 5), "Widget picker must dismiss before desktop capture")
        XCTAssertTrue(springboard.icons.firstMatch.waitForExistence(timeout: 5), "Capture must be on the Home Screen")
        let renderedDay = springboard.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
        XCTAssertTrue(renderedDay.waitForExistence(timeout: 30),
                      "Installed WidgetKit view must read the saved default event; missing/connection-error widgets are failures")
        capture("widgetkit-home-system-small")
        renderedDay.tap()
        XCTAssertTrue(app.buttons["save-day"].waitForExistence(timeout: 15), "Countdown widget tap must open its editor directly")
        XCTAssertEqual(app.state, .runningForeground)
        let openedName = app.textFields["day-name"]
        XCTAssertTrue(openedName.waitForExistence(timeout: 5))
        XCTAssertEqual(openedName.value as? String, name, "The widget must open its own day")
        capture("widgetkit-tap-day-detail")
        completed = true
    }

    @MainActor func testReturnOnlyLeavesOneLevel() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN", "-daymark.guestEntered", "YES"]
        app.launch()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 15))
        app.buttons["add-day"].tap()
        XCTAssertTrue(app.textFields["day-name"].waitForExistence(timeout: 5))
        app.buttons["kind-record"].tap()
        XCTAssertEqual(app.buttons["kind-record"].value as? String, "已选择")
        app.textFields["day-name"].tap(); dismissKeyboardTutorial(in: app)
        app.textFields["day-name"].typeText("返回回归测试\n")
        app.buttons["save-day"].tap()
        let day = app.buttons["day-返回回归测试"]
        XCTAssertTrue(day.waitForExistence(timeout: 5))
        day.tap()
        XCTAssertTrue(app.buttons["edit-day"].waitForExistence(timeout: 5))
        app.buttons["edit-day"].tap()
        XCTAssertTrue(app.buttons["save-day"].waitForExistence(timeout: 5))
        capture("return-before-tap")
        print("RETURN_TAP_BEGIN")
        let back = app.buttons["back"]
        XCTAssertGreaterThanOrEqual(back.frame.width, 43.5)
        XCTAssertGreaterThanOrEqual(back.frame.height, 43.5)
        back.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.91)).tap()
        XCTAssertTrue(app.buttons["edit-day"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["add-day"].isHittable)
        capture("return-after-tap")
        app.buttons["edit-day"].tap()
        XCTAssertTrue(app.buttons["save-day"].waitForExistence(timeout: 5))
        capture("return-before-swipe")
        print("RETURN_SWIPE_BEGIN")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.22, dy: 0.23))
            .press(forDuration: 0.05,
                   thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.24)),
                   withVelocity: .slow, thenHoldForDuration: 0.1)
        XCTAssertTrue(app.buttons["edit-day"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["add-day"].isHittable)
        capture("return-after-swipe")
        app.buttons["back"].tap()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 5))
    }

    @MainActor func testHorizontalBackLocksVerticalScrolling() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN", "-daymark.guestEntered", "YES",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"]
        app.launch()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 15))
        app.buttons["add-day"].tap()
        // Large text ensures that the form actually overflows the viewport.
        let marker = app.buttons["edit-style"]
        XCTAssertTrue(marker.waitForExistence(timeout: 5))
        let originalY = marker.frame.minY
        // A short diagonal return drag cancels horizontally. Its upward
        // component must never change the form's vertical scroll position.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.25))
            .press(forDuration: 0.05,
                   thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.215)),
                   withVelocity: .slow, thenHoldForDuration: 0.2)
        XCTAssertTrue(marker.exists)
        XCTAssertEqual(marker.frame.minY, originalY, accuracy: 3)
        // A fresh vertical gesture must still scroll the same form.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.30))
            .press(forDuration: 0.05,
                   thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)),
                   withVelocity: .slow, thenHoldForDuration: 0.2)
        XCTAssertLessThan(marker.frame.minY, originalY - 30)
        app.buttons["back"].tap()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 5))
    }

    @MainActor func testMainAreaCardNavigation() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
        XCTAssertTrue(app.buttons["open-sidebar"].waitForExistence(timeout: 15))
        func drag(_ x: CGFloat, _ endX: CGFloat, y: CGFloat = 0.25) {
            app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: endX, dy: y + 0.01)), withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTAssertTrue(app.buttons["sidebar-about"].waitForNonExistence(timeout: 5),
                      "The closed sidebar must not expose invisible VoiceOver actions")
        // A short main-area drag cancels; it must not leave the app between pages.
        drag(0.32, 0.42)
        capture("39-main-pan-cancelled")
        XCTAssertTrue(app.buttons["add-day"].isHittable)
        XCTAssertTrue(app.buttons["sidebar-about"].waitForNonExistence(timeout: 5))
        drag(0.22, 0.94)
        XCTAssertTrue(app.buttons["sidebar-about"].waitForExistence(timeout: 5))
        capture("40-main-pan-sidebar")
        // A short closing drag settles back to the open state.
        drag(0.60, 0.50, y: 0.70)
        XCTAssertTrue(app.buttons["sidebar-about"].isHittable)
        app.buttons["sidebar-home"].tap()
        XCTAssertTrue(app.buttons["sidebar-about"].isHittable)
        XCTAssertTrue(app.buttons["open-sidebar"].isEnabled)
        // Inspect every sidebar destination using the same full-size card shell.
        for (destination, screenshot) in [("widgets", "58-sidebar-widgets"), ("language", "59-sidebar-language"), ("about", "60-sidebar-about")] {
            app.buttons["sidebar-" + destination].tap()
            let settled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: app.buttons["open-sidebar"])
            XCTAssertEqual(XCTWaiter.wait(for: [settled], timeout: 5), .completed)
            capture(screenshot)
        }
        app.buttons["sidebar-language"].tap()
        app.buttons["sidebar-profile"].tap()
        XCTAssertTrue(app.buttons["profile-sync"].waitForExistence(timeout: 5))
        capture("41-sidebar-switched-card")
        let readyProfile = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: app.buttons["open-sidebar"])
        XCTAssertEqual(XCTWaiter.wait(for: [readyProfile], timeout: 5), .completed)
        // Start in the exposed sidebar, not the transformed card on the right.
        drag(0.60, 0.04, y: 0.70)
        XCTAssertTrue(app.buttons["sidebar-about"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["profile-sync"].isHittable)
        app.buttons["profile-sync"].tap()
        XCTAssertTrue(app.buttons["export-backup"].waitForExistence(timeout: 5))
        drag(0.30, 0.40, y: 0.25)
        XCTAssertTrue(app.buttons["export-backup"].exists)
        capture("42-main-back-cancelled")
        drag(0.22, 0.94, y: 0.25)
        XCTAssertTrue(app.buttons["profile-sync"].waitForExistence(timeout: 5))
        capture("43-main-back-completed")
        XCTAssertTrue(app.buttons["edit-profile-name"].isHittable)
        capture("44-profile-shared-avatar")
        let avatar = app.buttons["profile-avatar-picker"]
        let avatarReady = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: avatar)
        XCTAssertEqual(XCTWaiter.wait(for: [avatarReady], timeout: 5), .completed)
        avatar.tap()
        let cancelPhoto = app.buttons.matching(NSPredicate(format: "label IN %@", ["取消", "Cancel"])).firstMatch
        XCTAssertTrue(cancelPhoto.waitForExistence(timeout: 10))
        capture("46-profile-photo-picker")
        cancelPhoto.tap()
        XCTAssertTrue(app.buttons["edit-profile-name"].waitForExistence(timeout: 5))
        drag(0.22, 0.94)
        XCTAssertTrue(app.buttons["sidebar-home"].waitForExistence(timeout: 5))
        capture("45-profile-avatar-in-sidebar")
        app.buttons["sidebar-home"].tap()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 5))
        let readyHome = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: app.buttons["open-sidebar"])
        XCTAssertEqual(XCTWaiter.wait(for: [readyHome], timeout: 5), .completed)
        drag(0.94, 0.34, y: 0.45)
        XCTAssertTrue(app.buttons["sidebar-home"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["add-day"].isHittable)
    }

    @MainActor func testWidgetLinksProtectDrafts() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launchArguments += ["-daymark.guestEntered", "YES"]; app.launch()
        XCTAssertTrue(app.buttons["add-day"].waitForExistence(timeout: 15))
        app.buttons["add-day"].tap()
        let field = app.textFields["day-name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap(); dismissKeyboardTutorial(in: app); field.typeText("周末旅行\n")
        let settingsURL = try XCTUnwrap(URL(string: "daymark://widgets"))
        XCUIDevice.shared.system.open(settingsURL)
        XCTAssertTrue(app.buttons["继续编辑"].waitForExistence(timeout: 5))
        capture("48-widget-link-draft-protection")
        app.buttons["继续编辑"].tap()
        XCTAssertEqual(field.value as? String, "周末旅行")
        XCUIDevice.shared.system.open(settingsURL)
        XCTAssertTrue(app.buttons["放弃修改"].waitForExistence(timeout: 5))
        app.buttons["放弃修改"].tap()
        XCTAssertTrue(app.buttons["add-widget-profile"].waitForExistence(timeout: 10))
        capture("49-empty-widget-settings-link")
        XCTAssertFalse(app.buttons["back"].exists)
        XCUIDevice.shared.system.open(try XCTUnwrap(URL(string: "daymark://day/00000000-0000-0000-0000-000000000000")))
        XCTAssertTrue(app.buttons["add-widget-profile"].waitForExistence(timeout: 10))
        capture("50-stale-widget-settings-link")
    }

    @MainActor func testGuestLoginAndNativeUpdateAlerts() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN", "-daymark.guestEntered", "NO"]
        app.launch()
        XCTAssertTrue(app.buttons["open-sidebar"].waitForExistence(timeout: 15))
        app.buttons["open-sidebar"].tap(); app.buttons["sidebar-profile"].tap()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.45)).tap()
        XCTAssertTrue(app.buttons["continue-guest"].waitForExistence(timeout: 5))
        capture("53-login-guest")
        XCTAssertFalse(app.buttons["sign-in"].isEnabled)
        let account = app.textFields["login-account"]
        account.tap(); dismissKeyboardTutorial(in: app); account.typeText("test-account")
        let password = app.secureTextFields["login-password"]
        password.tap(); password.typeText("local-test-password")
        app.buttons["sign-in"].tap()
        XCTAssertTrue(app.alerts.buttons["备份并同步"].waitForExistence(timeout: 5))
        capture("54-login-sync-confirmation")
        app.alerts.buttons["取消"].tap()
        app.buttons["continue-guest"].tap()
        XCTAssertTrue(app.buttons["profile-sync"].waitForExistence(timeout: 5))
        app.buttons["profile-sync"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["cloud-sync-status"].waitForExistence(timeout: 5))
        capture("55-cloud-sync-guest")
        app.terminate()
        for mode in ["available", "failed"] {
            app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN", "-update-test-" + mode]
            app.launch()
            XCTAssertTrue(app.buttons["open-sidebar"].waitForExistence(timeout: 15))
            app.buttons["open-sidebar"].tap(); app.buttons["sidebar-about"].tap()
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.45)).tap()
            XCTAssertTrue(app.buttons["check-updates"].waitForExistence(timeout: 5))
            app.buttons["check-updates"].tap()
            XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 10))
            let left = app.alerts.buttons[mode == "available" ? "稍后" : "取消"]
            let right = app.alerts.buttons[mode == "available" ? "更新" : "重试"]
            XCTAssertEqual(left.frame.midY, right.frame.midY, accuracy: 3)
            XCTAssertLessThan(left.frame.minX, right.frame.minX)
            capture(mode == "available" ? "56-update-available" : "57-update-failed")
            left.tap()
            XCTAssertTrue(app.alerts.firstMatch.waitForNonExistence(timeout: 5))
            app.terminate()
        }
    }

    @MainActor private func selectFilter(_ filter: String, in app: XCUIApplication) {
        XCTAssertTrue(app.buttons["filter-menu"].waitForExistence(timeout: 5))
        app.buttons["filter-menu"].tap()
        let choice = app.buttons["filter-" + filter]
        XCTAssertTrue(choice.waitForExistence(timeout: 5))
        choice.tap()
    }

    @MainActor private func dismissKeyboardTutorial(in app: XCUIApplication) {
        let tutorial = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Speed up your typing")).firstMatch
        if tutorial.exists && app.buttons["Continue"].exists { app.buttons["Continue"].tap() }
    }

    @MainActor private func capture(_ name: String) {
        dismissKeyboardTutorial(in: XCUIApplication())
        // Snapshot after the longest app transition (480 ms) settles.
        Thread.sleep(forTimeInterval: 0.6)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways
        add(attachment)
    }
}
