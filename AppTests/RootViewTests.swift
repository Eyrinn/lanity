// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

@testable import Lanity
import SwiftUI
import Testing

@MainActor
@Test func theAppOpensOnDay() {
    #expect(RootView().currentPage == .day)
    #expect(LaunchOptions.standard.startPage == .day)
}

@MainActor
@Test func theRootViewOpensOnTheStartPageItIsGiven() {
    #expect(RootView(startPage: .habits).currentPage == .habits)
    #expect(RootView(startPage: .more).currentPage == .more)
}

@MainActor
@Test func thePagesBuild() {
    _ = RootView().body
    _ = MoreToComePage().body
    _ = SettingsSheet().body
}

@Test func thePagesRunFromMoreToComeThroughDayToHabits() {
    #expect(Page.allCases == [.more, .day, .habits])
    #expect(Page.day.index == 1)
    #expect(Page(index: 0) == .more)
    #expect(Page(index: 2) == .habits)
    #expect(Page(index: 3) == nil)
    #expect(Page(index: -1) == nil)
}

@Test func voiceOverReadsThePageNameAndItsPosition() {
    #expect(Page.day.accessibilityDescription == "Day, page 2 of 3")
    #expect(Page.more.accessibilityDescription == "More to come, page 1 of 3")
    #expect(Page.habits.accessibilityDescription == "Habits, page 3 of 3")
}

@Test func aPhoneWithAHomeButtonTakesTheCompactInsets() {
    let insets = PageInsets(safeArea: EdgeInsets(top: 20, leading: 0, bottom: 0, trailing: 0))
    #expect(insets.top == 32)
    #expect(insets.sides == 20)
    #expect(insets.bottom == 20)
}

@Test func aPhoneWithAHomeIndicatorTakesTheRegularInsets() {
    let insets = PageInsets(safeArea: EdgeInsets(top: 59, leading: 0, bottom: 34, trailing: 0))
    #expect(insets.top == 60)
    #expect(insets.sides == 24)
    #expect(insets.bottom == 40)
}

@Test func theTopBarNeverSitsInsideTheSafeArea() {
    let insets = PageInsets(safeArea: EdgeInsets(top: 62, leading: 0, bottom: 34, trailing: 0))
    #expect(insets.top == 62)
}
