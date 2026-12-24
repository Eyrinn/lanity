// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import XCTest

/// Swipes the pager from Day to each side, as a person moves between the pages, in the light
/// and the dark appearance. The page dots tell which page is on the screen: VoiceOver reads
/// their value, such as "Day, page 2 of 3".
final class PagerSwipeTests: XCTestCase {
    @MainActor
    func testSwipingFromDayInTheLightAppearance() throws {
        try swipeFromDay(in: .light)
    }

    @MainActor
    func testSwipingFromDayInTheDarkAppearance() throws {
        try swipeFromDay(in: .dark)
    }

    /// Opens the app with no start page, then swipes right to More to come, and left through
    /// Day to Habits. A screenshot of each page is kept with the test result.
    @MainActor
    private func swipeFromDay(in appearance: XCUIDevice.Appearance) throws {
        continueAfterFailure = false
        XCUIDevice.shared.appearance = appearance
        let app = XCUIApplication()
        app.launchArguments = ["-seed", "empty", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        let dots = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "Pages"))
            .firstMatch
        XCTAssertTrue(dots.waitForExistence(timeout: 10), "The page dots are not on the screen.")

        try expect(dots, toRead: "Day, page 2 of 3", app: app, named: "day")

        app.swipeRight()
        try expect(dots, toRead: "More to come, page 1 of 3", app: app, named: "more-to-come")
        XCTAssertTrue(app.staticTexts["More to come"].exists, "The More to come title is not shown.")

        app.swipeLeft()
        try expect(dots, toRead: "Day, page 2 of 3", app: app, named: "day-again")

        app.swipeLeft()
        try expect(dots, toRead: "Habits, page 3 of 3", app: app, named: "habits")
    }

    /// Waits until the page dots read `value`, then keeps a screenshot named after the page
    /// and the appearance.
    @MainActor
    private func expect(
        _ dots: XCUIElement,
        toRead value: String,
        app: XCUIApplication,
        named name: String
    ) throws {
        let reads = NSPredicate(format: "value == %@", value)
        let expectation = XCTNSPredicateExpectation(predicate: reads, object: dots)
        let result = XCTWaiter().wait(for: [expectation], timeout: 5)
        XCTAssertEqual(
            result, .completed,
            "The page dots read \(String(describing: dots.value)), not \(value)."
        )
        let appearance = XCUIDevice.shared.appearance == .dark ? "dark" : "light"
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "\(name)-\(appearance)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
