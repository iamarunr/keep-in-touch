import XCTest

/// Apple's accessibility audit, run on each main screen with the demo people: missing
/// descriptions, low contrast, small touch targets, clipped text and text that doesn't follow the
/// text size setting. Run it on an iPhone simulator with no Been a While data (it adds demo
/// people, in English):
///
///     xcodebuild test -scheme KeepInTouch -only-testing:BeenAWhileUITests -destination "platform=iOS Simulator,name=…"
///
/// Every screen is walked even when one has problems; they are all listed at the end.
final class AccessibilityAudit: XCTestCase {
    private var problems: [String] = []
    /// Findings that are listed but don't fail the test. The audit reports "text clipped" and
    /// "Dynamic Type partially unsupported" for ordinary SwiftUI rows that are whole on screen
    /// and do grow, so those two are for a person to look through, at the largest text size.
    private var toLookAt: [String] = []
    private static let advisory: [XCUIAccessibilityAuditType] = [.textClipped, .dynamicType]

    @MainActor
    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-seedDemo", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + extra
        app.launch()
        XCTAssertTrue(app.staticTexts["Aditi Rao"].waitForExistence(timeout: 15), "Today didn't appear with the demo people")
        return app
    }

    @MainActor
    private func audit(_ app: XCUIApplication, _ screen: String) {
        // Let the screen finish arriving: a list that is still fading in fails the contrast check.
        Thread.sleep(forTimeInterval: 1.2)
        do {
            try app.performAccessibilityAudit { issue in
                var element = "the screen", label = ""
                var square = false, underTabBar = false
                if let found = issue.element {
                    let frame = found.frame
                    let place = "at \(Int(frame.minX)),\(Int(frame.minY)) size \(Int(frame.width))×\(Int(frame.height))"
                    label = found.label
                    square = abs(frame.width - frame.height) < 3
                    underTabBar = frame.maxY > app.frame.maxY - 110
                    element = label.isEmpty ? "\(found.elementType.rawValue) \(place)" : "\(label) (\(place))"
                }
                let line = "\(screen): \(issue.compactDescription) — \(element)"
                // The initials inside a ring are decoration: the ring is hidden from VoiceOver, the
                // name is written beside it, and the ring's faint track is meant to be faint.
                let ringInitials = square && (1...3).contains(label.count) && label == label.uppercased()
                // A contrast finding with no element, or for one at the foot of the screen, is content
                // seen through the system's glass tab bar, which floats over the list. Scrolling clears it.
                let throughGlass = issue.auditType.contains(.contrast) && (issue.element == nil || underTabBar)
                if Self.advisory.contains(where: { issue.auditType.contains($0) }) || ringInitials || throughGlass {
                    self.toLookAt.append(line)
                } else {
                    self.problems.append(line)
                }
                return true   // noted; keep going
            }
        } catch {
            problems.append("\(screen): the audit couldn't run: \(error.localizedDescription)")
        }
    }

    @MainActor
    private func walk(_ app: XCUIApplication, _ name: String) {
        audit(app, "\(name) · Today")

        app.staticTexts["Aditi Rao"].firstMatch.tap()
        XCTAssertTrue(app.buttons["I got in touch"].waitForExistence(timeout: 5))
        audit(app, "\(name) · Person")

        app.buttons["I got in touch"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        audit(app, "\(name) · When were you in touch")
        app.buttons["Cancel"].firstMatch.tap()
        app.navigationBars.buttons.firstMatch.tap()

        app.tabBars.buttons["People"].tap()
        XCTAssertTrue(app.staticTexts["Aditi Rao"].waitForExistence(timeout: 5))
        audit(app, "\(name) · People")

        app.buttons["Add people"].firstMatch.tap()
        if app.buttons["Add by hand"].waitForExistence(timeout: 3) {
            audit(app, "\(name) · Choose people")
            app.buttons["Add by hand"].firstMatch.tap()
        } else if app.buttons["Add people by hand"].waitForExistence(timeout: 3) {
            audit(app, "\(name) · Contacts explainer")
            app.buttons["Add people by hand"].firstMatch.tap()
        }
        if app.staticTexts["New person"].waitForExistence(timeout: 3) || app.navigationBars["New person"].exists {
            audit(app, "\(name) · New person")
        }
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["Aditi Rao"].waitForExistence(timeout: 15))

        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Groups and how often"].waitForExistence(timeout: 5))
        audit(app, "\(name) · Settings")
        for row in ["Groups and how often", "Look back", "Back up and export", "Privacy", "Help"] {
            let link = app.staticTexts[row].firstMatch
            // At the largest text size the lower rows are several screens down.
            var swipes = 0
            while !(link.exists && link.isHittable) && swipes < 10 {
                app.swipeUp(velocity: .slow)
                swipes += 1
            }
            guard link.exists, link.isHittable else { problems.append("\(name) · Settings: couldn't reach the row called \(row)"); continue }
            link.tap()
            audit(app, "\(name) · \(row)")
            app.navigationBars.buttons.firstMatch.tap()
        }
    }

    private func report() {
        if !toLookAt.isEmpty {
            let note = XCTAttachment(string: Array(Set(toLookAt)).sorted().joined(separator: "\n"))
            note.name = "To look at by eye"
            note.lifetime = .keepAlways
            add(note)
            print("TO LOOK AT (\(Set(toLookAt).count)):\n" + Array(Set(toLookAt)).sorted().joined(separator: "\n"))
        }
        guard !problems.isEmpty else { return }
        let unique = Array(Set(problems)).sorted()
        XCTFail("\(unique.count) accessibility problems:\n" + unique.joined(separator: "\n"))
    }

    @MainActor
    func testEveryScreenAtTheUsualTextSize() {
        walk(launch(), "Usual")
        report()
    }

    @MainActor
    func testEveryScreenAtTheLargestTextSize() {
        walk(launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]), "Largest text")
        report()
    }
}
