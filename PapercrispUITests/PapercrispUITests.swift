import XCTest

final class PapercrispUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
    }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func openTab(_ title: String) {
        let tab = app.tabBars.buttons[title]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "Tab \(title) missing")
        tab.tap()
    }

    private func openSettings() {
        let gear = app.buttons["Settings"].firstMatch
        XCTAssertTrue(gear.waitForExistence(timeout: 12), "Settings button missing")
        gear.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10), "Settings sheet did not open")
    }

    private func closeSettings() {
        let done = app.navigationBars["Settings"].buttons["Done"].firstMatch
        if done.exists { done.tap() }
    }

    private func importPhoto(at index: Int) {
        let importButton = app.buttons["Import Photos"].firstMatch
        XCTAssertTrue(importButton.waitForExistence(timeout: 15), "Import Photos button missing")
        importButton.tap()
        let photos = app.images.matching(identifier: "PXGGridLayout-Info")
        XCTAssertTrue(photos.firstMatch.waitForExistence(timeout: 12), "Photo picker grid missing")
        let target = photos.element(boundBy: index)
        XCTAssertTrue(target.waitForExistence(timeout: 5), "Photo at index \(index) missing")
        target.tap()
        var doneButton = app.buttons["Done"].firstMatch
        if !doneButton.waitForExistence(timeout: 6) {
            doneButton = app.buttons["Add"].firstMatch
        }
        XCTAssertTrue(doneButton.waitForExistence(timeout: 6), "Picker Done button missing")
        let enabled = NSPredicate(format: "isEnabled == true")
        let expectation = XCTNSPredicateExpectation(predicate: enabled, object: doneButton)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: 6), .completed, "Picker Done stayed disabled")
        doneButton.tap()
    }

    func test01_ImportAndEraseAndPersist() throws {
        attach("01_scan_home")
        importPhoto(at: 1)
        let eraseButton = app.buttons["Erase handwriting"].firstMatch
        XCTAssertTrue(eraseButton.waitForExistence(timeout: 45), "Detail screen did not appear after import")
        attach("02_detail_after_import")

        eraseButton.tap()
        let saveButton = app.buttons["Save as blank copy"].firstMatch
        XCTAssertTrue(saveButton.waitForExistence(timeout: 35), "Erase view did not appear")
        let enabled = NSPredicate(format: "isEnabled == true")
        let expectation = XCTNSPredicateExpectation(predicate: enabled, object: saveButton)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: 30), .completed, "Erase did not finish")
        attach("03_erase_preview")
        saveButton.tap()

        let blankText = app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] 'Blank'")).firstMatch
        XCTAssertTrue(blankText.waitForExistence(timeout: 35), "Blank copy detail did not appear")
        attach("04_blank_copy")

        app.terminate()
        app.launch()
        openTab("Library")
        let savedCard = app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] 'Blank'")).firstMatch
        XCTAssertTrue(savedCard.waitForExistence(timeout: 15), "Saved blank document did not persist in Library")
        attach("05_library_after_relaunch")
    }

    func test02_AskLocalAndDeepAI() throws {
        importPhoto(at: 0)
        let eraseButton = app.buttons["Erase handwriting"].firstMatch
        XCTAssertTrue(eraseButton.waitForExistence(timeout: 45), "Receipt detail did not appear after import")
        let close = app.buttons["Close"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 5), "Close detail button missing")
        close.tap()
        let duplicateAlert = app.alerts["Already scanned?"].firstMatch
        if duplicateAlert.waitForExistence(timeout: 3) {
            duplicateAlert.buttons["OK"].tap()
        }
        openTab("Ask")
        XCTAssertTrue(app.navigationBars["Ask"].waitForExistence(timeout: 10), "Ask screen missing")
        let suggestion = app.buttons["Ask: How much did I spend on receipts?"].firstMatch
        if suggestion.waitForExistence(timeout: 5) {
            suggestion.tap()
        } else {
            let field = app.textFields["Question"].firstMatch
            XCTAssertTrue(field.waitForExistence(timeout: 8), "Ask field missing")
            field.tap()
            field.typeText("How much did I spend on receipts?")
            app.buttons["Send question"].firstMatch.tap()
        }
        let amountText = app.staticTexts.containing(NSPredicate(format: "label CONTAINS '57.54'")).firstMatch
        XCTAssertTrue(amountText.waitForExistence(timeout: 20), "Local answer with receipt total did not appear")
        attach("06_ask_local_answer")

        let deepToggle = app.buttons["Deep AI"].firstMatch
        XCTAssertTrue(deepToggle.waitForExistence(timeout: 5), "Deep AI toggle missing")
        deepToggle.tap()
        let field = app.textFields["Question"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 8), "Question field missing")
        field.tap()
        field.typeText("Which store is on the receipt and what is the total? Answer in one sentence.")
        app.buttons["Send question"].firstMatch.tap()
        let cloudAnswer = app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] 'CVS' AND label CONTAINS '57.54'")).firstMatch
        XCTAssertTrue(cloudAnswer.waitForExistence(timeout: 120), "Cloud AI answer did not arrive")
        XCTAssertTrue(app.staticTexts["GLM-5.3-Flash"].firstMatch.waitForExistence(timeout: 5), "Cloud engine badge missing")
        attach("07_ask_deep_ai")
    }

    func test03_ReceiptsExport() throws {
        openTab("Library")
        let receiptCard = app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] 'CVS'")).firstMatch
        XCTAssertTrue(receiptCard.waitForExistence(timeout: 12), "Receipt document card missing")
        receiptCard.tap()
        let receiptsTool = app.buttons["Receipts"].firstMatch
        XCTAssertTrue(receiptsTool.waitForExistence(timeout: 15), "Receipts tool missing in detail")
        receiptsTool.tap()
        let exportCSV = app.buttons["Export CSV"].firstMatch
        XCTAssertTrue(exportCSV.waitForExistence(timeout: 15), "Receipt export screen missing")
        let merchantField = app.textFields["Merchant"].firstMatch
        XCTAssertTrue(merchantField.waitForExistence(timeout: 8), "Merchant field missing")
        attach("08_receipts_review")
        exportCSV.tap()
        let shareSheet = app.otherElements["ActivityListView"].firstMatch
        let copyButton = app.buttons["Copy"].firstMatch
        let shareAppeared = shareSheet.waitForExistence(timeout: 12) || copyButton.waitForExistence(timeout: 12)
        XCTAssertTrue(shareAppeared, "Share sheet did not appear after exporting receipts")
        attach("09_receipts_share")
    }

    func test04_FeedbackSubmit() throws {
        openSettings()
        let contact = app.buttons["Contact Support"].firstMatch
        var attempts = 0
        while !contact.exists && attempts < 6 {
            app.swipeUp()
            attempts += 1
        }
        let contactCell = app.staticTexts["Contact Support"].firstMatch
        XCTAssertTrue(contact.waitForExistence(timeout: 8) || contactCell.waitForExistence(timeout: 8), "Contact Support row missing")
        if contact.exists { contact.tap() } else { contactCell.tap() }
        XCTAssertTrue(app.staticTexts["What's this about?"].waitForExistence(timeout: 10), "Feedback form did not open")
        attach("10_feedback_form")
        let bugTile = app.buttons["Bug Report"].firstMatch
        XCTAssertTrue(bugTile.waitForExistence(timeout: 5), "Bug Report tile missing")
        bugTile.tap()
        let nameField = app.textFields["Your name"].firstMatch
        XCTAssertTrue(nameField.waitForExistence(timeout: 5), "Name field missing")
        nameField.tap()
        nameField.typeText("Papercrisp QA")
        let emailField = app.textFields["Email address"].firstMatch
        emailField.tap()
        emailField.typeText("iocompile67692@gmail.com")
        let messageField = app.textViews["Message"].firstMatch
        XCTAssertTrue(messageField.waitForExistence(timeout: 5), "Message field missing")
        messageField.tap()
        messageField.typeText("Automated QA verification of the in-app feedback form. Please ignore.")
        let keyboardDone = app.toolbars.buttons["Done"].firstMatch
        if keyboardDone.waitForExistence(timeout: 3) { keyboardDone.tap() }
        let submit = app.buttons["Send feedback"].firstMatch
        XCTAssertTrue(submit.waitForExistence(timeout: 5), "Submit button missing")
        submit.tap()
        let success = app.staticTexts["Thank you! Your feedback has been sent."].firstMatch
        XCTAssertTrue(success.waitForExistence(timeout: 25), "Feedback success message did not appear")
        attach("11_feedback_success")
    }

    func test05_PaywallAndLegalLinks() throws {
        openSettings()
        let upgrade = app.buttons["Upgrade to Pro"].firstMatch
        XCTAssertTrue(upgrade.waitForExistence(timeout: 12), "Upgrade button missing")
        upgrade.tap()
        let notNow = app.buttons["Not now"].firstMatch
        XCTAssertTrue(notNow.waitForExistence(timeout: 12), "Paywall did not open")
        XCTAssertTrue(app.buttons["Restore Purchases"].firstMatch.waitForExistence(timeout: 5), "Restore purchases missing on paywall")
        XCTAssertTrue(app.links["Privacy Policy"].firstMatch.waitForExistence(timeout: 5), "Privacy Policy link missing on paywall")
        XCTAssertTrue(app.links["Terms of Use"].firstMatch.waitForExistence(timeout: 5), "Terms link missing on paywall")
        attach("12_paywall")
        notNow.tap()
        closeSettings()
    }
}
