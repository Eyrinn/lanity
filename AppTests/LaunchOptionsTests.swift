// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
@testable import Lanity
import LocalStore
import Testing

private let app = "/Applications/Lanity.app/Lanity"

@Test func withNoArgumentsTheAppStartsTheStandardWay() {
    #expect(LaunchOptions(arguments: [app], configuration: .debug) == .standard)
}

@Test func aDebugBuildReadsEveryLaunchArgument() {
    let options = LaunchOptions(
        arguments: [app, "-startPage", "habits", "-now", "2026-12-23T09:41:00Z",
                    "-seed", "demo", "-sheet", "about"],
        configuration: .debug
    )
    #expect(options.startPage == .habits)
    #expect(options.now == Date(timeIntervalSince1970: 1_798_018_860))
    #expect(options.seed == .demo)
    #expect(options.sheet == .about)
}

@Test func aDebugBuildReadsEachPageAndSheet() {
    for page in Page.allCases {
        let options = LaunchOptions(arguments: [app, "-startPage", page.rawValue], configuration: .debug)
        #expect(options.startPage == page)
    }
    for sheet in ["settings", "howToUse", "about"] {
        let options = LaunchOptions(arguments: [app, "-sheet", sheet], configuration: .debug)
        #expect(options.sheet?.rawValue == sheet)
    }
    #expect(LaunchOptions(arguments: [app, "-seed", "empty"], configuration: .debug).seed == .empty)
}

@Test func aDateAloneFixesThatDateInTheDeviceTimeZoneForEveryDayBoundary() throws {
    let options = LaunchOptions(arguments: [app, "-now", "2026-12-23"], configuration: .debug)
    let now = try #require(options.now)
    for hour in 0...CalendarSettings.latestDayBoundaryHour {
        let settings = CalendarSettings(dayBoundaryHour: hour, firstWeekday: .monday)
        #expect(settings.day(of: now, in: .current) == Day(year: 2026, month: 12, day: 23),
                "a new day that starts at \(hour):00")
    }
}

@Test func anArgumentWithAnUnknownValueIsIgnored() {
    let options = LaunchOptions(
        arguments: [app, "-startPage", "settings", "-now", "yesterday", "-seed", "full", "-sheet", "help"],
        configuration: .debug
    )
    #expect(options == .standard)
}

@Test func anArgumentWithNoValueIsIgnored() {
    #expect(LaunchOptions(arguments: [app, "-startPage"], configuration: .debug) == .standard)
}

@Test func aReleaseBuildIgnoresTheLaunchArguments() {
    let options = LaunchOptions(
        arguments: [app, "-startPage", "habits", "-now", "2026-12-23T09:41:00Z",
                    "-seed", "demo", "-sheet", "settings"],
        configuration: .release
    )
    #expect(options == .standard)
}

@Test func theTestsRunInADebugBuild() {
    #expect(BuildConfiguration.current == .debug)
}

@Test func theDemoSeedAddsSyntheticHabitsWithAHistory() async throws {
    let store = try LocalDatabase.inMemory()
    let today = Day(year: 2026, month: 12, day: 23)
    try await DemoHabits.add(to: store, today: today, at: Date(timeIntervalSince1970: 1_798_018_860))
    let habits = try await store.habits()
    #expect(habits.count == 4)
    #expect(habits.allSatisfy { $0.history.storedValue(on: today.adding(days: -1)) >= 0 })
    #expect(habits.contains { $0.history.storedValue(on: today) > 0 })
}
