// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Foundation

/// A habit the user tracks. Name, emoji and unit are not versioned: a rename shows in all
/// of the habit's history. The parts that past days are judged by live in `HabitRule`.
public struct Habit: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var emoji: String
    /// What a value counts, such as "glasses" or "minutes". Values are whole numbers.
    public var unit: String
    /// The habit's place in the order of the Habits screen.
    public var position: Int
    public let createdAt: Date
    /// The moment the habit was archived, or nil while it is active.
    public var archivedAt: Date?
    public var remindersEnabled: Bool

    public init(id: UUID, name: String, emoji: String, unit: String, position: Int,
                createdAt: Date, archivedAt: Date? = nil, remindersEnabled: Bool) {
        self.id = id
        self.name = name
        self.emoji = emoji
        self.unit = unit
        self.position = position
        self.createdAt = createdAt
        self.archivedAt = archivedAt
        self.remindersEnabled = remindersEnabled
    }

    public var isArchived: Bool { archivedAt != nil }
}

/// Why a set of goals cannot be made.
public enum HabitGoalsError: Error, Hashable, Sendable {
    case dailyGoalBelowOne
    case stepBelowOne
    case noWeekdays
    case monthlyGoalBelowOne
}

/// What a habit asks for: the parts of a habit that past days are judged by.
public struct HabitGoals: Hashable, Sendable {
    /// The value that makes a scheduled day done.
    public let dailyGoal: Int
    /// The amount one tap adds.
    public let step: Int
    /// The weekdays the habit is scheduled on. Never empty.
    public let weekdays: Set<Weekday>
    /// The number of done days the week asks for, from 1 to the number of weekdays.
    public let weeklyQuota: Int
    /// The monthly goal the user set, or nil to use the suggested one.
    public let monthlyGoal: Int?

    /// A weekly quota outside 1 to the number of weekdays is moved to the nearest end of
    /// that range. With no quota, the quota is the number of weekdays.
    public init(dailyGoal: Int, step: Int = 1, weekdays: Set<Weekday> = Set(Weekday.allCases),
                weeklyQuota: Int? = nil, monthlyGoal: Int? = nil) throws(HabitGoalsError) {
        guard dailyGoal >= 1 else { throw .dailyGoalBelowOne }
        guard step >= 1 else { throw .stepBelowOne }
        guard !weekdays.isEmpty else { throw .noWeekdays }
        if let monthlyGoal, monthlyGoal < 1 { throw .monthlyGoalBelowOne }
        self.dailyGoal = dailyGoal
        self.step = step
        self.weekdays = weekdays
        self.weeklyQuota = min(max(weeklyQuota ?? weekdays.count, 1), weekdays.count)
        self.monthlyGoal = monthlyGoal
    }

    /// The same goals on other weekdays. A quota above the new number of weekdays drops to
    /// that number.
    public func selecting(_ weekdays: Set<Weekday>) throws(HabitGoalsError) -> HabitGoals {
        try HabitGoals(dailyGoal: dailyGoal, step: step, weekdays: weekdays,
                       weeklyQuota: weeklyQuota, monthlyGoal: monthlyGoal)
    }

    /// Whether the habit is scheduled on `day`.
    public func isScheduled(on day: Day) -> Bool { weekdays.contains(day.weekday) }

    /// The number of days in `month` the habit is scheduled on.
    public func scheduledDayCount(in month: Month) -> Int {
        month.days.count(where: isScheduled(on:))
    }

    /// The weekly quota times the month's scheduled days, divided by the number of
    /// weekdays, rounded down and at least 1.
    public func suggestedMonthlyGoal(in month: Month) -> Int {
        max(1, weeklyQuota * scheduledDayCount(in: month) / weekdays.count)
    }

    /// The goal `month` asks for: the goal the user set, capped at the month's scheduled
    /// days, or the suggested goal when the user set none.
    public func monthlyGoal(in month: Month) -> Int {
        guard let monthlyGoal else { return suggestedMonthlyGoal(in: month) }
        return min(monthlyGoal, scheduledDayCount(in: month))
    }
}

/// One version of a habit's goals. It applies from its effective day until the effective
/// day of the next version.
public struct HabitRule: Hashable, Sendable {
    public let effectiveDay: Day
    public let goals: HabitGoals

    public init(effectiveDay: Day, goals: HabitGoals) {
        self.effectiveDay = effectiveDay
        self.goals = goals
    }
}

/// One change to a day's value. Entries are never edited: a correction is a new entry.
public struct Entry: Identifiable, Hashable, Sendable {
    public enum Kind: String, CaseIterable, Hashable, Sendable {
        /// A step recorded with a tap.
        case tap
        /// A change the user made to a day's value by hand.
        case correction
        /// A value the user filled in for a past day.
        case backfill
    }

    public let id: UUID
    /// The day the entry counts for, fixed when it is written. A later change of the day
    /// boundary does not move it.
    public let day: Day
    /// The signed amount the entry adds to the day's value.
    public let delta: Int
    /// The moment the entry was written.
    public let recordedAt: Date
    public let kind: Kind

    public init(id: UUID, day: Day, delta: Int, recordedAt: Date, kind: Kind) {
        self.id = id
        self.day = day
        self.delta = delta
        self.recordedAt = recordedAt
        self.kind = kind
    }
}

/// A time of day at which a habit reminds the user.
public struct ReminderTime: Hashable, Comparable, Sendable {
    /// The most reminder times one habit can have.
    public static let maxPerHabit = 10

    /// Minutes since midnight, from 0 to 1439.
    public let minuteOfDay: Int

    /// Nil when `minuteOfDay` is outside 0 to 1439.
    public init?(minuteOfDay: Int) {
        guard (0..<1440).contains(minuteOfDay) else { return nil }
        self.minuteOfDay = minuteOfDay
    }

    /// Nil when the hour is outside 0 to 23 or the minute outside 0 to 59.
    public init?(hour: Int, minute: Int) {
        guard (0..<24).contains(hour), (0..<60).contains(minute) else { return nil }
        self.minuteOfDay = hour * 60 + minute
    }

    public var hour: Int { minuteOfDay / 60 }
    public var minute: Int { minuteOfDay % 60 }

    public static func < (lhs: ReminderTime, rhs: ReminderTime) -> Bool {
        lhs.minuteOfDay < rhs.minuteOfDay
    }
}

/// Why a habit draft cannot be made.
public enum HabitDraftError: Error, Hashable, Sendable {
    /// More reminder times than `ReminderTime.maxPerHabit`.
    case tooManyReminders(Int)
    /// A reminder time given more than once.
    case repeatedReminder(ReminderTime)
}

/// What the user enters to create a habit or to change one.
public struct HabitDraft: Hashable, Sendable {
    public var name: String
    public var emoji: String
    public var unit: String
    public var goals: HabitGoals
    public var remindersEnabled: Bool
    /// The reminder times in order, each once.
    public let reminders: [ReminderTime]

    /// The reminder times are kept in order. A time given twice is refused, and so are
    /// more than `ReminderTime.maxPerHabit` times. A refused draft is never made, so no
    /// save can give a habit such reminder times.
    public init(name: String, emoji: String, unit: String, goals: HabitGoals,
                remindersEnabled: Bool = false,
                reminders: [ReminderTime] = []) throws(HabitDraftError) {
        let sorted = reminders.sorted()
        if let repeated = zip(sorted, sorted.dropFirst()).first(where: { $0 == $1 })?.0 {
            throw .repeatedReminder(repeated)
        }
        guard sorted.count <= ReminderTime.maxPerHabit else {
            throw .tooManyReminders(sorted.count)
        }
        self.name = name
        self.emoji = emoji
        self.unit = unit
        self.goals = goals
        self.remindersEnabled = remindersEnabled
        self.reminders = sorted
    }
}
