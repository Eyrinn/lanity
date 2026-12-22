// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

/// A day of the week. The raw values follow `Calendar`'s weekday numbering: Sunday is 1.
public enum Weekday: Int, CaseIterable, Comparable, Hashable, Sendable, Codable {
    case sunday = 1, monday, tuesday, wednesday, thursday, friday, saturday

    public static func < (lhs: Weekday, rhs: Weekday) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// A calendar date in the proleptic Gregorian calendar, with no time and no time zone.
///
/// A habit's entries, goals and progress are all kept by day. A moment becomes a day only
/// through `CalendarSettings.day(of:in:)`, which applies the day boundary.
public struct Day: Hashable, Comparable, Sendable, Codable {
    public let year: Int
    public let month: Int
    public let day: Int

    /// The date `year`-`month`-`day`. The month must be 1 to 12 and the day must exist in
    /// that month.
    public init(year: Int, month: Int, day: Int) {
        precondition((1...12).contains(month), "month \(month) is not 1 to 12")
        precondition((1...Self.dayCount(year: year, month: month)).contains(day),
                     "day \(day) does not exist in \(year)-\(month)")
        self.year = year
        self.month = month
        self.day = day
    }

    /// The day that is `ordinal` days after 1970-01-01.
    public init(ordinal: Int) {
        // Civil date from a day count, after Howard Hinnant's public-domain
        // `civil_from_days` algorithm.
        let z = ordinal + 719_468
        let era = (z >= 0 ? z : z - 146_096) / 146_097
        let dayOfEra = z - era * 146_097
        let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let shiftedMonth = (5 * dayOfYear + 2) / 153
        let day = dayOfYear - (153 * shiftedMonth + 2) / 5 + 1
        let month = shiftedMonth < 10 ? shiftedMonth + 3 : shiftedMonth - 9
        let year = yearOfEra + era * 400 + (month <= 2 ? 1 : 0)
        self.init(year: year, month: month, day: day)
    }

    /// The number of days from 1970-01-01 to this day, negative before it.
    public var ordinal: Int {
        // Day count from a civil date, after Howard Hinnant's public-domain
        // `days_from_civil` algorithm.
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yearOfEra = y - era * 400
        let dayOfYear = (153 * (month > 2 ? month - 3 : month + 9) + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return era * 146_097 + dayOfEra - 719_468
    }

    public var weekday: Weekday {
        // 1970-01-01 was a Thursday.
        let index = ((ordinal + 4) % 7 + 7) % 7
        return Weekday(rawValue: index + 1)!
    }

    /// The calendar month this day is in.
    public var calendarMonth: Month { Month(year: year, month: month) }

    public func adding(days: Int) -> Day { Day(ordinal: ordinal + days) }

    /// The number of days from this day to `other`; negative when `other` is earlier.
    public func days(until other: Day) -> Int { other.ordinal - ordinal }

    public static func < (lhs: Day, rhs: Day) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    static func dayCount(year: Int, month: Int) -> Int {
        switch month {
        case 2:
            let leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
            return leap ? 29 : 28
        case 4, 6, 9, 11:
            return 30
        default:
            return 31
        }
    }
}

extension Day: CustomStringConvertible {
    /// The day as `YYYY-MM-DD`.
    public var description: String {
        let y = String(year)
        let m = month < 10 ? "0\(month)" : "\(month)"
        let d = day < 10 ? "0\(day)" : "\(day)"
        return "\(String(repeating: "0", count: max(0, 4 - y.count)))\(y)-\(m)-\(d)"
    }
}

/// A calendar month.
public struct Month: Hashable, Comparable, Sendable, Codable {
    public let year: Int
    public let month: Int

    public init(year: Int, month: Int) {
        precondition((1...12).contains(month), "month \(month) is not 1 to 12")
        self.year = year
        self.month = month
    }

    public var dayCount: Int { Day.dayCount(year: year, month: month) }

    public var firstDay: Day { Day(year: year, month: month, day: 1) }

    public var lastDay: Day { Day(year: year, month: month, day: dayCount) }

    /// Every day of the month, in order.
    public var days: [Day] { (1...dayCount).map { Day(year: year, month: month, day: $0) } }

    public static func < (lhs: Month, rhs: Month) -> Bool {
        (lhs.year, lhs.month) < (rhs.year, rhs.month)
    }
}
