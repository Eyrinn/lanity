// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Foundation

/// When a new day starts and which day starts the week. `Core` takes these as a value
/// and never reads storage. The habit store keeps them between launches, read and written
/// through `HabitStoring`.
public struct CalendarSettings: Hashable, Sendable, Codable {
    /// The latest hour at which a new day can start.
    public static let latestDayBoundaryHour = 6

    /// The settings to use when none were saved: a new day starts at 00:00, and the week
    /// starts on the first weekday of `calendar`, which is usually the device's calendar.
    public static func defaults(for calendar: Calendar) -> CalendarSettings {
        CalendarSettings(firstWeekday: Weekday(rawValue: calendar.firstWeekday) ?? .monday)
    }

    /// The hour at which a new day starts, from 0 (midnight) to 6.
    public let dayBoundaryHour: Int
    /// The day each week starts on.
    public let firstWeekday: Weekday

    /// An hour outside 0 to 6 is moved to the nearest end of that range.
    public init(dayBoundaryHour: Int = 0, firstWeekday: Weekday) {
        self.dayBoundaryHour = min(max(dayBoundaryHour, 0), Self.latestDayBoundaryHour)
        self.firstWeekday = firstWeekday
    }

    /// The day `moment` counts for: its calendar date in `timeZone`, one day earlier when
    /// the local time is before the day boundary.
    ///
    /// The boundary is compared with the local wall-clock hour rather than subtracted as a
    /// duration, so a daylight saving change on that night does not move a moment to the
    /// wrong side of the boundary.
    public func day(of moment: Date, in timeZone: TimeZone) -> Day {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let date = Day(year: calendar.component(.year, from: moment),
                       month: calendar.component(.month, from: moment),
                       day: calendar.component(.day, from: moment))
        let hour = calendar.component(.hour, from: moment)
        return hour < dayBoundaryHour ? date.adding(days: -1) : date
    }

    /// The first day of the week that contains `day`.
    public func weekStart(of day: Day) -> Day {
        let offset = (day.weekday.rawValue - firstWeekday.rawValue + 7) % 7
        return day.adding(days: -offset)
    }

    /// The seven days of the week that contains `day`, in order.
    public func week(of day: Day) -> [Day] {
        let start = weekStart(of: day)
        return (0..<7).map { start.adding(days: $0) }
    }
}
