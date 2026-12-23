// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import GRDB
@testable import LocalStore
import Testing

// Every test uses a fixed time zone and fixed moments, and no test reads the clock.

private let timeZone = TimeZone(identifier: "Europe/Lisbon")!

/// The moment at `hour`:`minute` on `day` in `timeZone`. Whole seconds only, because the
/// database keeps moments to the millisecond.
private func moment(_ day: Day, _ hour: Int, _ minute: Int = 0) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day,
                                              hour: hour, minute: minute))!
}

private let monday = Day(year: 2027, month: 3, day: 1)
private let tuesday = monday.adding(days: 1)
private let wednesday = monday.adding(days: 2)

private func goals(_ dailyGoal: Int, step: Int = 1,
                   weekdays: Set<Weekday> = Set(Weekday.allCases)) throws -> HabitGoals {
    try HabitGoals(dailyGoal: dailyGoal, step: step, weekdays: weekdays)
}

private func draft(_ name: String = "Water", goals: HabitGoals,
                   reminders: [ReminderTime] = []) throws -> HabitDraft {
    try HabitDraft(name: name, emoji: "💧", unit: "glasses", goals: goals,
                   remindersEnabled: !reminders.isEmpty, reminders: reminders)
}

private func snapshot(_ id: Habit.ID, in store: LocalDatabase) async throws -> HabitSnapshot {
    try #require(try await store.habits().first { $0.id == id })
}

private func rowCount(_ table: String, of id: Habit.ID, in store: LocalDatabase) async throws -> Int {
    try await store.writer.read { db in
        try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM \(table) WHERE habitId = ?",
                         arguments: [id]) ?? 0
    }
}

// MARK: Round trips

@Test func aCreatedHabitReadsBackWithItsRuleAndReminders() async throws {
    let store = try LocalDatabase.inMemory()
    let reminders = [ReminderTime(hour: 20, minute: 0)!, ReminderTime(hour: 8, minute: 30)!]
    let goals = try HabitGoals(dailyGoal: 8, step: 2, weekdays: [.monday, .friday],
                               weeklyQuota: 1, monthlyGoal: 5)
    let id = try await store.createHabit(draft(goals: goals, reminders: reminders),
                                         on: monday, at: moment(monday, 9))

    let read = try await snapshot(id, in: store)
    #expect(read.habit == Habit(id: id, name: "Water", emoji: "💧", unit: "glasses",
                                position: 0, createdAt: moment(monday, 9),
                                remindersEnabled: true))
    #expect(read.history.rules == [HabitRule(effectiveDay: monday, goals: goals)])
    #expect(read.history.entries.isEmpty)
    #expect(read.reminders == reminders.sorted())
}

@Test func habitsReadInTheOrderTheyWereCreated() async throws {
    let store = try LocalDatabase.inMemory()
    let first = try await store.createHabit(draft("Read", goals: goals(1)), on: monday,
                                            at: moment(monday, 9))
    let second = try await store.createHabit(draft("Walk", goals: goals(1)), on: monday,
                                             at: moment(monday, 10))
    #expect(try await store.habits().map(\.id) == [first, second])
}

@Test func entriesReadBackWithTheirDayMomentAndKind() async throws {
    let store = try LocalDatabase.inMemory()
    let id = try await store.createHabit(draft(goals: goals(3)), on: monday,
                                         at: moment(monday, 9))
    try await store.recordStep(for: id, on: tuesday, at: moment(tuesday, 7))
    try await store.correctDay(tuesday, for: id, to: 3, at: moment(tuesday, 8))
    try await store.backfillDay(monday, for: id, to: 2, today: tuesday, at: moment(tuesday, 9))

    let history = try await snapshot(id, in: store).history
    #expect(history.entries.map(\.kind) == [.backfill, .tap, .correction])
    #expect(history.entries.map(\.delta) == [2, 1, 2])
    #expect(history.entries.map(\.recordedAt)
            == [moment(tuesday, 9), moment(tuesday, 7), moment(tuesday, 8)])
    #expect(history.value(on: monday) == 2)
    #expect(history.value(on: tuesday) == 3)
}

@Test func aHabitAndTodaysValueSurviveARestart() async throws {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString).appendingPathExtension("sqlite")
    defer { try? FileManager.default.removeItem(at: url) }
    let id: Habit.ID
    do {
        let store = try LocalDatabase(url: url)
        id = try await store.createHabit(draft(goals: goals(2)), on: monday,
                                         at: moment(monday, 9))
        try await store.recordStep(for: id, on: monday, at: moment(monday, 10))
    }
    let reopened = try LocalDatabase(url: url)
    let read = try await snapshot(id, in: reopened)
    #expect(read.habit.name == "Water")
    #expect(read.history.value(on: monday) == 1)
}

// MARK: Goals over time

@Test func aRaisedGoalLeavesYesterdayDone() async throws {
    let store = try LocalDatabase.inMemory()
    let id = try await store.createHabit(draft(goals: goals(2)), on: monday,
                                         at: moment(monday, 9))
    try await store.recordStep(for: id, on: monday, at: moment(monday, 10))
    try await store.recordStep(for: id, on: monday, at: moment(monday, 11))
    try await store.updateHabit(id, to: draft(goals: goals(3)), on: tuesday)
    try await store.recordStep(for: id, on: tuesday, at: moment(tuesday, 10))
    try await store.recordStep(for: id, on: tuesday, at: moment(tuesday, 11))

    let history = try await snapshot(id, in: store).history
    #expect(history.isDone(monday))
    #expect(history.value(on: monday) == 2)
    #expect(history.rule(on: tuesday)?.goals.dailyGoal == 3)
    #expect(!history.isDone(tuesday))
}

@Test func aSecondSaveOnTheSameDayReplacesThatDaysRule() async throws {
    let store = try LocalDatabase.inMemory()
    let id = try await store.createHabit(draft(goals: goals(2)), on: monday,
                                         at: moment(monday, 9))
    try await store.updateHabit(id, to: draft(goals: goals(3)), on: tuesday)
    try await store.updateHabit(id, to: draft(goals: goals(4)), on: tuesday)

    #expect(try await snapshot(id, in: store).history.rules
            == [HabitRule(effectiveDay: monday, goals: goals(2)),
                HabitRule(effectiveDay: tuesday, goals: goals(4))])
    #expect(try await rowCount("habit_rule", of: id, in: store) == 2)
}

@Test func aSaveWithTheSameGoalsWritesNoRule() async throws {
    let store = try LocalDatabase.inMemory()
    let id = try await store.createHabit(draft(goals: goals(2)), on: monday,
                                         at: moment(monday, 9))
    try await store.updateHabit(id, to: draft("Drink water", goals: goals(2)), on: tuesday)

    let read = try await snapshot(id, in: store)
    #expect(try read.history.rules == [HabitRule(effectiveDay: monday, goals: goals(2))])
    #expect(read.habit.name == "Drink water")
}

// The logical day can move back: a later day boundary, or a time zone to the west, makes
// the current day the one before. A save on that earlier day is still the newest save.

@Test func aSaveOnAnEarlierDayIsNotOverriddenByARuleSavedForALaterDay() async throws {
    let store = try LocalDatabase.inMemory()
    let id = try await store.createHabit(draft(goals: goals(2)), on: monday,
                                         at: moment(monday, 9))
    try await store.updateHabit(id, to: draft(goals: goals(3)), on: wednesday)
    try await store.updateHabit(id, to: draft(goals: goals(4)), on: tuesday)

    let history = try await snapshot(id, in: store).history
    #expect(try history.rules == [HabitRule(effectiveDay: monday, goals: goals(2)),
                                  HabitRule(effectiveDay: tuesday, goals: goals(4))])
    #expect(try history.rule(on: wednesday)?.goals == goals(4))
}

@Test func aSaveOnAnEarlierDayWithThatDaysGoalsRemovesARuleSavedForALaterDay() async throws {
    let store = try LocalDatabase.inMemory()
    let id = try await store.createHabit(draft(goals: goals(2)), on: monday,
                                         at: moment(monday, 9))
    try await store.updateHabit(id, to: draft(goals: goals(3)), on: wednesday)
    try await store.updateHabit(id, to: draft(goals: goals(2)), on: tuesday)

    let history = try await snapshot(id, in: store).history
    #expect(try history.rules == [HabitRule(effectiveDay: monday, goals: goals(2))])
    #expect(try history.rule(on: wednesday)?.goals == goals(2))
}

@Test func anUpdateReplacesTheReminderTimes() async throws {
    let store = try LocalDatabase.inMemory()
    let id = try await store.createHabit(
        draft(goals: goals(1), reminders: [ReminderTime(hour: 8, minute: 0)!]),
        on: monday, at: moment(monday, 9))
    let later = [ReminderTime(hour: 21, minute: 15)!, ReminderTime(hour: 12, minute: 0)!]
    try await store.updateHabit(id, to: draft(goals: goals(1), reminders: later), on: monday)
    #expect(try await snapshot(id, in: store).reminders == later.sorted())
}

// MARK: Refused writes

@Test func elevenReminderTimesAreRefusedAndTheHabitKeepsItsTimes() async throws {
    let store = try LocalDatabase.inMemory()
    let earlier = [ReminderTime(hour: 8, minute: 0)!, ReminderTime(hour: 20, minute: 0)!]
    let id = try await store.createHabit(draft(goals: goals(1), reminders: earlier),
                                         on: monday, at: moment(monday, 9))
    let eleven = (0..<11).compactMap { ReminderTime(hour: $0 + 6, minute: 30) }
    #expect(eleven.count == 11)

    await #expect(throws: HabitDraftError.tooManyReminders(11)) {
        try await store.updateHabit(id, to: draft(goals: goals(1), reminders: eleven),
                                    on: tuesday)
    }
    await #expect(throws: HabitDraftError.repeatedReminder(earlier[0])) {
        try await store.updateHabit(id, to: draft(goals: goals(1),
                                                  reminders: earlier + [earlier[0]]),
                                    on: tuesday)
    }
    #expect(try await snapshot(id, in: store).reminders == earlier)
    #expect(try await rowCount("reminder", of: id, in: store) == 2)
}

@Test func aStepAtTheGoalIsRefusedAndTheValueStaysAtTheGoal() async throws {
    let store = try LocalDatabase.inMemory()
    let id = try await store.createHabit(draft(goals: goals(2)), on: monday,
                                         at: moment(monday, 9))
    try await store.recordStep(for: id, on: monday, at: moment(monday, 10))
    try await store.recordStep(for: id, on: monday, at: moment(monday, 11))

    await #expect(throws: HabitWriteError.outsideGoal(value: 3, dailyGoal: 2)) {
        try await store.recordStep(for: id, on: monday, at: moment(monday, 12))
    }
    let history = try await snapshot(id, in: store).history
    #expect(history.value(on: monday) == 2)
    #expect(history.entries.count == 2)
}

@Test func aCorrectionOutsideTheGoalIsRefused() async throws {
    let store = try LocalDatabase.inMemory()
    let id = try await store.createHabit(draft(goals: goals(2)), on: monday,
                                         at: moment(monday, 9))
    await #expect(throws: HabitWriteError.outsideGoal(value: -1, dailyGoal: 2)) {
        try await store.correctDay(monday, for: id, to: -1, at: moment(monday, 10))
    }
    await #expect(throws: HabitWriteError.outsideGoal(value: 3, dailyGoal: 2)) {
        try await store.correctDay(monday, for: id, to: 3, at: moment(monday, 10))
    }
    #expect(try await snapshot(id, in: store).history.entries.isEmpty)
}

@Test func aBackfillOfAnUnscheduledOrFutureDayIsRefused() async throws {
    let store = try LocalDatabase.inMemory()
    let id = try await store.createHabit(draft(goals: goals(1, weekdays: [.monday])),
                                         on: monday, at: moment(monday, 9))
    await #expect(throws: HabitWriteError.notScheduled(tuesday)) {
        try await store.backfillDay(tuesday, for: id, to: 1, today: wednesday,
                                    at: moment(wednesday, 9))
    }
    await #expect(throws: HabitWriteError.notInPast(wednesday)) {
        try await store.backfillDay(wednesday, for: id, to: 1, today: wednesday,
                                    at: moment(wednesday, 9))
    }
    await #expect(throws: HabitWriteError.beforeCreation(monday.adding(days: -7))) {
        try await store.backfillDay(monday.adding(days: -7), for: id, to: 1, today: wednesday,
                                    at: moment(wednesday, 9))
    }
    #expect(try await snapshot(id, in: store).history.entries.isEmpty)
}

@Test func writesToAMissingHabitAreRefused() async throws {
    let store = try LocalDatabase.inMemory()
    let missing = UUID()
    await #expect(throws: HabitWriteError.habitNotFound) {
        try await store.recordStep(for: missing, on: monday, at: moment(monday, 9))
    }
    await #expect(throws: HabitWriteError.habitNotFound) {
        try await store.updateHabit(missing, to: draft(goals: goals(1)), on: monday)
    }
    await #expect(throws: HabitWriteError.habitNotFound) {
        try await store.deleteHabit(missing)
    }
}

// MARK: Day boundary

@Test func changingTheDayBoundaryDoesNotMoveAnEntry() async throws {
    let store = try LocalDatabase.inMemory()
    let id = try await store.createHabit(draft(goals: goals(3)), on: monday,
                                         at: moment(monday, 9))
    let lateNight = moment(tuesday, 0, 30)
    let before = CalendarSettings(dayBoundaryHour: 2, firstWeekday: .monday)
    try await store.recordStep(for: id, on: before.day(of: lateNight, in: timeZone),
                               at: lateNight)

    // With the boundary at midnight the same moment would fall on Tuesday, but the entry
    // keeps the day it was written for.
    let after = CalendarSettings(dayBoundaryHour: 0, firstWeekday: .monday)
    #expect(after.day(of: lateNight, in: timeZone) == tuesday)
    let history = try await snapshot(id, in: store).history
    #expect(history.entries.map(\.day) == [monday])
    #expect(history.value(on: monday) == 1)
    #expect(history.value(on: tuesday) == 0)
}

// MARK: Calendar settings

@Test func withNoSavedSettingsTheStoreReadsTheDefaults() async throws {
    let store = try LocalDatabase.inMemory()
    #expect(try await store.calendarSettings() == CalendarSettings.defaults(for: .current))
}

@Test func calendarSettingsSurviveARestart() async throws {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString).appendingPathExtension("sqlite")
    defer { try? FileManager.default.removeItem(at: url) }
    let saved = CalendarSettings(dayBoundaryHour: 4, firstWeekday: .sunday)
    do {
        let store = try LocalDatabase(url: url)
        try await store.saveCalendarSettings(saved)
    }
    let reopened = try LocalDatabase(url: url)
    let read = try await reopened.calendarSettings()
    #expect(read == saved)
    #expect(read.dayBoundaryHour == 4)
    #expect(read.firstWeekday == .sunday)
}

@Test func aSecondSaveReplacesTheCalendarSettings() async throws {
    let store = try LocalDatabase.inMemory()
    try await store.saveCalendarSettings(CalendarSettings(dayBoundaryHour: 4, firstWeekday: .sunday))
    let later = CalendarSettings(dayBoundaryHour: 2, firstWeekday: .monday)
    try await store.saveCalendarSettings(later)

    #expect(try await store.calendarSettings() == later)
    let rows = try await store.writer.read { db in
        try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM calendar_settings") ?? 0
    }
    #expect(rows == 1)
}

@Test func savingANewDayBoundaryDoesNotMoveAnEntry() async throws {
    let store = try LocalDatabase.inMemory()
    let before = CalendarSettings(dayBoundaryHour: 2, firstWeekday: .monday)
    try await store.saveCalendarSettings(before)
    let id = try await store.createHabit(draft(goals: goals(3)), on: monday,
                                         at: moment(monday, 9))
    let lateNight = moment(tuesday, 0, 30)
    try await store.recordStep(for: id, on: try await store.calendarSettings()
                                   .day(of: lateNight, in: timeZone),
                               at: lateNight)

    try await store.saveCalendarSettings(CalendarSettings(dayBoundaryHour: 0,
                                                          firstWeekday: .monday))
    let history = try await snapshot(id, in: store).history
    #expect(history.entries.map(\.day) == [monday])
    #expect(history.value(on: monday) == 1)
}

// MARK: Order, archive and delete

@Test func reorderingPutsTheActiveHabitsInTheGivenOrder() async throws {
    let store = try LocalDatabase.inMemory()
    var ids: [Habit.ID] = []
    for name in ["Read", "Walk", "Water"] {
        ids.append(try await store.createHabit(draft(name, goals: goals(1)), on: monday,
                                               at: moment(monday, 9)))
    }
    try await store.reorderHabits([ids[2], ids[0], ids[1]])
    #expect(try await store.habits().map(\.id) == [ids[2], ids[0], ids[1]])

    await #expect(throws: HabitWriteError.orderMismatch) {
        try await store.reorderHabits([ids[0], ids[1]])
    }
    await #expect(throws: HabitWriteError.orderMismatch) {
        try await store.reorderHabits([ids[0], ids[1], ids[1]])
    }
}

@Test func anArchivedHabitKeepsItsHistoryAndARestoredOneComesLast() async throws {
    let store = try LocalDatabase.inMemory()
    let first = try await store.createHabit(draft("Read", goals: goals(1)), on: monday,
                                            at: moment(monday, 9))
    let second = try await store.createHabit(draft("Walk", goals: goals(1)), on: monday,
                                             at: moment(monday, 9))
    try await store.recordStep(for: first, on: monday, at: moment(monday, 10))
    try await store.archiveHabit(first, at: moment(tuesday, 9))

    let archived = try await snapshot(first, in: store)
    #expect(archived.habit.archivedAt == moment(tuesday, 9))
    #expect(archived.history.value(on: monday) == 1)
    // The active order no longer names the archived habit.
    try await store.reorderHabits([second])

    try await store.restoreHabit(first)
    let habits = try await store.habits()
    #expect(habits.map(\.id) == [second, first])
    #expect(habits.allSatisfy { !$0.habit.isArchived })
    #expect(habits.last?.history.value(on: monday) == 1)
}

@Test func deletingAHabitRemovesItsRulesEntriesAndReminders() async throws {
    let store = try LocalDatabase.inMemory()
    let kept = try await store.createHabit(
        draft("Read", goals: goals(1), reminders: [ReminderTime(hour: 7, minute: 0)!]),
        on: monday, at: moment(monday, 9))
    let id = try await store.createHabit(
        draft(goals: goals(2), reminders: [ReminderTime(hour: 8, minute: 0)!]),
        on: monday, at: moment(monday, 9))
    try await store.updateHabit(id, to: draft(goals: goals(3)), on: tuesday)
    try await store.recordStep(for: id, on: monday, at: moment(monday, 10))
    try await store.recordStep(for: kept, on: monday, at: moment(monday, 10))

    try await store.deleteHabit(id)

    #expect(try await store.habits().map(\.id) == [kept])
    for table in ["habit_rule", "entry", "reminder"] {
        #expect(try await rowCount(table, of: id, in: store) == 0, "\(table) kept a row")
        #expect(try await rowCount(table, of: kept, in: store) == 1, "\(table) lost a row")
    }
}

// MARK: Observation

@Test func observedSnapshotsArriveAfterEveryWrite() async throws {
    let store = try LocalDatabase.inMemory()
    var updates = store.habitUpdates().makeAsyncIterator()
    #expect(try await updates.next()?.isEmpty == true)

    let id = try await store.createHabit(draft(goals: goals(2)), on: monday,
                                         at: moment(monday, 9))
    #expect(try await updates.next()?.map(\.id) == [id])

    try await store.recordStep(for: id, on: monday, at: moment(monday, 10))
    #expect(try await updates.next()?.first?.history.value(on: monday) == 1)

    try await store.archiveHabit(id, at: moment(monday, 11))
    #expect(try await updates.next()?.first?.habit.isArchived == true)

    try await store.deleteHabit(id)
    #expect(try await updates.next()?.isEmpty == true)
}
