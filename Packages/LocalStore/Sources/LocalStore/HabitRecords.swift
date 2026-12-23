// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import GRDB

/// A row that holds a value `Core` cannot accept.
public enum LocalStoreError: Error, Hashable, Sendable {
    /// A reminder time outside 0 to 1439 minutes.
    case invalidReminderTime(Int)
    /// An entry kind that `Entry.Kind` does not name.
    case invalidEntryKind(String)
    /// A first weekday outside 1 (Sunday) to 7 (Saturday).
    case invalidFirstWeekday(Int)
}

/// A row of the `habit` table.
struct HabitRecord: Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "habit"

    var id: UUID
    var name: String
    var emoji: String
    var unit: String
    var position: Int
    var createdAt: Date
    var archivedAt: Date?
    var remindersEnabled: Bool

    init(_ habit: Habit) {
        id = habit.id
        name = habit.name
        emoji = habit.emoji
        unit = habit.unit
        position = habit.position
        createdAt = habit.createdAt
        archivedAt = habit.archivedAt
        remindersEnabled = habit.remindersEnabled
    }

    var habit: Habit {
        Habit(id: id, name: name, emoji: emoji, unit: unit, position: position,
              createdAt: createdAt, archivedAt: archivedAt, remindersEnabled: remindersEnabled)
    }
}

/// A row of the `habit_rule` table: one version of a habit's goals.
struct HabitRuleRecord: Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "habit_rule"

    var habitId: UUID
    /// `Day.ordinal` of the day the rule takes effect.
    var effectiveDay: Int
    var dailyGoal: Int
    var step: Int
    /// One bit per weekday: bit 0 is Sunday, bit 6 is Saturday.
    var weekdays: Int
    var weeklyQuota: Int
    var monthlyGoal: Int?

    init(habitId: UUID, rule: HabitRule) {
        self.habitId = habitId
        effectiveDay = rule.effectiveDay.ordinal
        dailyGoal = rule.goals.dailyGoal
        step = rule.goals.step
        weekdays = rule.goals.weekdays.reduce(0) { $0 | 1 << ($1.rawValue - 1) }
        weeklyQuota = rule.goals.weeklyQuota
        monthlyGoal = rule.goals.monthlyGoal
    }

    func rule() throws -> HabitRule {
        let days = Set(Weekday.allCases.filter { weekdays & 1 << ($0.rawValue - 1) != 0 })
        let goals = try HabitGoals(dailyGoal: dailyGoal, step: step, weekdays: days,
                                   weeklyQuota: weeklyQuota, monthlyGoal: monthlyGoal)
        return HabitRule(effectiveDay: Day(ordinal: effectiveDay), goals: goals)
    }
}

/// A row of the `entry` table.
struct EntryRecord: Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "entry"

    var id: UUID
    var habitId: UUID
    /// `Day.ordinal` of the day the entry counts for.
    var day: Int
    var delta: Int
    var recordedAt: Date
    var kind: String

    init(habitId: UUID, entry: Entry) {
        id = entry.id
        self.habitId = habitId
        day = entry.day.ordinal
        delta = entry.delta
        recordedAt = entry.recordedAt
        kind = entry.kind.rawValue
    }

    func entry() throws -> Entry {
        guard let kind = Entry.Kind(rawValue: kind) else {
            throw LocalStoreError.invalidEntryKind(kind)
        }
        return Entry(id: id, day: Day(ordinal: day), delta: delta, recordedAt: recordedAt,
                     kind: kind)
    }
}

/// A row of the `reminder` table.
struct ReminderRecord: Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "reminder"

    var habitId: UUID
    var minuteOfDay: Int

    init(habitId: UUID, reminder: ReminderTime) {
        self.habitId = habitId
        minuteOfDay = reminder.minuteOfDay
    }

    func reminder() throws -> ReminderTime {
        guard let time = ReminderTime(minuteOfDay: minuteOfDay) else {
            throw LocalStoreError.invalidReminderTime(minuteOfDay)
        }
        return time
    }
}

/// The one row of the `calendar_settings` table.
struct CalendarSettingsRecord: Codable, Hashable, Sendable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "calendar_settings"

    /// Always 1: the table keeps one row.
    var id = 1
    var dayBoundaryHour: Int
    /// `Weekday.rawValue`: 1 is Sunday, 7 is Saturday.
    var firstWeekday: Int

    init(_ settings: CalendarSettings) {
        dayBoundaryHour = settings.dayBoundaryHour
        firstWeekday = settings.firstWeekday.rawValue
    }

    func settings() throws -> CalendarSettings {
        guard let weekday = Weekday(rawValue: firstWeekday) else {
            throw LocalStoreError.invalidFirstWeekday(firstWeekday)
        }
        return CalendarSettings(dayBoundaryHour: dayBoundaryHour, firstWeekday: weekday)
    }
}
