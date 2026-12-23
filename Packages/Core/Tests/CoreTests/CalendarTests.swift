// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import Testing

/// A fixed time zone, so the tests do not depend on the machine they run on.
let testTimeZone = TimeZone(identifier: "Europe/Berlin")!

/// The moment at a local wall-clock time in `testTimeZone`.
func moment(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = testTimeZone
    return calendar.date(from: DateComponents(year: year, month: month, day: day,
                                              hour: hour, minute: minute))!
}

@Suite struct DayTests {
    @Test func ordinalRoundTrips() {
        #expect(Day(year: 1970, month: 1, day: 1).ordinal == 0)
        #expect(Day(year: 1969, month: 12, day: 31).ordinal == -1)
        #expect(Day(year: 2000, month: 3, day: 1).ordinal == 11_017)
        for ordinal in [-800_000, -1, 0, 59, 60, 10_957, 20_000, 2_000_000] {
            #expect(Day(ordinal: ordinal).ordinal == ordinal)
        }
    }

    @Test func addingDaysCrossesMonthsAndYears() {
        #expect(Day(year: 2026, month: 12, day: 31).adding(days: 1) == Day(year: 2027, month: 1, day: 1))
        #expect(Day(year: 2028, month: 2, day: 28).adding(days: 1) == Day(year: 2028, month: 2, day: 29))
        #expect(Day(year: 2027, month: 2, day: 28).adding(days: 1) == Day(year: 2027, month: 3, day: 1))
        #expect(Day(year: 2027, month: 3, day: 1).days(until: Day(year: 2027, month: 2, day: 27)) == -2)
    }

    @Test func weekdays() {
        #expect(Day(year: 1970, month: 1, day: 1).weekday == .thursday)
        #expect(Day(year: 2026, month: 12, day: 21).weekday == .monday)
        #expect(Day(year: 2026, month: 12, day: 27).weekday == .sunday)
        #expect(Day(year: 1969, month: 12, day: 28).weekday == .sunday)
    }

    @Test func monthsKnowTheirLength() {
        #expect(Month(year: 2027, month: 2).dayCount == 28)
        #expect(Month(year: 2028, month: 2).dayCount == 29)
        #expect(Month(year: 2100, month: 2).dayCount == 28)
        #expect(Month(year: 2000, month: 2).dayCount == 29)
        #expect(Month(year: 2026, month: 12).days.count == 31)
        #expect(Month(year: 2027, month: 4).lastDay == Day(year: 2027, month: 4, day: 30))
    }

    @Test func orderAndText() {
        #expect(Day(year: 2026, month: 12, day: 31) < Day(year: 2027, month: 1, day: 1))
        #expect(Day(year: 2027, month: 1, day: 5).description == "2027-01-05")
    }
}

@Suite struct LogicalDayTests {
    let tuesday = Day(year: 2026, month: 12, day: 22)
    let monday = Day(year: 2026, month: 12, day: 21)

    @Test func aStepBeforeTheBoundaryCountsForThePreviousDay() {
        let settings = CalendarSettings(dayBoundaryHour: 3, firstWeekday: .monday)
        #expect(settings.day(of: moment(2026, 12, 22, 1, 30), in: testTimeZone) == monday)
    }

    @Test func aStepAtTheBoundaryCountsForThatDay() {
        let settings = CalendarSettings(dayBoundaryHour: 3, firstWeekday: .monday)
        #expect(settings.day(of: moment(2026, 12, 22, 3, 0), in: testTimeZone) == tuesday)
        #expect(settings.day(of: moment(2026, 12, 22, 2, 59), in: testTimeZone) == monday)
    }

    @Test func theDefaultBoundaryIsMidnight() {
        let settings = CalendarSettings(firstWeekday: .monday)
        #expect(settings.dayBoundaryHour == 0)
        #expect(settings.day(of: moment(2026, 12, 22, 0, 0), in: testTimeZone) == tuesday)
        #expect(settings.day(of: moment(2026, 12, 21, 23, 59), in: testTimeZone) == monday)
    }

    @Test func theBoundaryIsAWholeHourFromMidnightToSix() {
        #expect(CalendarSettings(dayBoundaryHour: 9, firstWeekday: .monday).dayBoundaryHour == 6)
        #expect(CalendarSettings(dayBoundaryHour: -1, firstWeekday: .monday).dayBoundaryHour == 0)
    }

    @Test func theDayIsTakenInTheGivenTimeZone() {
        let settings = CalendarSettings(firstWeekday: .monday)
        let lateInBerlin = moment(2026, 12, 22, 23, 30)
        #expect(settings.day(of: lateInBerlin, in: testTimeZone) == tuesday)
        let tokyo = TimeZone(identifier: "Asia/Tokyo")!
        #expect(settings.day(of: lateInBerlin, in: tokyo) == Day(year: 2026, month: 12, day: 23))
    }

    @Test func aDaylightSavingNightKeepsTheWallClockBoundary() {
        // Clocks in Berlin go from 02:00 to 03:00 on 2027-03-28. At 03:30 that morning
        // only two and a half hours have passed since midnight, but the local time is
        // after a 03:00 boundary, so the moment counts for the 28th.
        let settings = CalendarSettings(dayBoundaryHour: 3, firstWeekday: .monday)
        #expect(settings.day(of: moment(2027, 3, 28, 3, 30), in: testTimeZone)
                == Day(year: 2027, month: 3, day: 28))
    }
}

@Suite struct WeekTests {
    @Test func aSundayBelongsToThePreviousWeekWhenWeeksStartOnMonday() {
        let settings = CalendarSettings(firstWeekday: .monday)
        let sunday = Day(year: 2026, month: 12, day: 27)
        #expect(settings.weekStart(of: sunday) == Day(year: 2026, month: 12, day: 21))
        #expect(settings.weekStart(of: Day(year: 2026, month: 12, day: 28)) == Day(year: 2026, month: 12, day: 28))
    }

    @Test func aSundayStartsTheWeekWhenWeeksStartOnSunday() {
        let settings = CalendarSettings(firstWeekday: .sunday)
        let sunday = Day(year: 2026, month: 12, day: 27)
        #expect(settings.weekStart(of: sunday) == sunday)
        #expect(settings.week(of: Day(year: 2026, month: 12, day: 30)).first == sunday)
        #expect(settings.week(of: sunday).last == Day(year: 2027, month: 1, day: 2))
    }
}

@Suite struct CalendarSettingsDefaultsTests {
    @Test func theDefaultsStartTheDayAtMidnightAndTheWeekOnTheCalendarsFirstWeekday() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 1
        #expect(CalendarSettings.defaults(for: calendar)
                == CalendarSettings(dayBoundaryHour: 0, firstWeekday: .sunday))
        calendar.firstWeekday = 2
        #expect(CalendarSettings.defaults(for: calendar)
                == CalendarSettings(dayBoundaryHour: 0, firstWeekday: .monday))
        calendar.firstWeekday = 7
        #expect(CalendarSettings.defaults(for: calendar).firstWeekday == .saturday)
    }
}
