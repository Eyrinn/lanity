// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Foundation

/// One habit as the store holds it at one moment: the habit, its rule versions, its
/// entries and its reminder times.
public struct HabitSnapshot: Identifiable, Hashable, Sendable {
    public let habit: Habit
    public let history: HabitHistory
    /// The reminder times in order, each once.
    public let reminders: [ReminderTime]

    public init(habit: Habit, history: HabitHistory, reminders: [ReminderTime]) {
        self.habit = habit
        self.history = history
        self.reminders = reminders
    }

    public var id: Habit.ID { habit.id }
}

/// The habits on the device, as the app sees them. An implementation that keeps the habits
/// in the local database belongs in `LocalStore`, because `Core` never imports a storage
/// library.
///
/// Days are passed in rather than computed by the store: the caller turns a moment into a
/// day with `CalendarSettings.day(of:in:)`. Every write that changes a day's value is
/// checked the way `HabitHistory` checks it, and a refused write throws a
/// `HabitWriteError` and writes nothing.
public protocol HabitStoring: Sendable {
    /// Every habit, active and archived, in `position` order.
    func habits() async throws -> [HabitSnapshot]

    /// The habits as `habits()` reads them: now, and again after every write.
    func habitUpdates() -> AsyncThrowingStream<[HabitSnapshot], any Error>

    /// Adds an active habit after the others, with one rule effective on `day`.
    /// Returns its id.
    func createHabit(_ draft: HabitDraft, on day: Day, at moment: Date) async throws -> Habit.ID

    /// Saves the draft's name, emoji, unit and reminders for the whole history. When the
    /// goals differ from the rule in force on `day`, they become a rule effective on
    /// `day`, replacing a rule already effective on that day. A rule effective after `day`
    /// was saved before this save, so it is removed, and the goals of this save are in force
    /// from `day` on.
    func updateHabit(_ id: Habit.ID, to draft: HabitDraft, on day: Day) async throws

    /// Puts the active habits in the order of `ids`, which names each of them once.
    func reorderHabits(_ ids: [Habit.ID]) async throws

    /// Archives a habit. Its rules, entries and reminders are kept.
    func archiveHabit(_ id: Habit.ID, at moment: Date) async throws

    /// Makes an archived habit active again, after the other active habits.
    func restoreHabit(_ id: Habit.ID) async throws

    /// Deletes a habit with all of its rules, entries and reminder times.
    func deleteHabit(_ id: Habit.ID) async throws

    /// Writes a tap entry of the step in force on `day`.
    func recordStep(for id: Habit.ID, on day: Day, at moment: Date) async throws

    /// Writes a correction entry that sets `day`'s value to `value`.
    func correctDay(_ day: Day, for id: Habit.ID, to value: Int, at moment: Date) async throws

    /// Writes a backfill entry that sets the past `day`'s value to `value`.
    func backfillDay(_ day: Day, for id: Habit.ID, to value: Int, today: Day,
                     at moment: Date) async throws

    /// The saved calendar settings. When none were saved, the defaults that
    /// `CalendarSettings.defaults(for:)` gives for the device's calendar.
    func calendarSettings() async throws -> CalendarSettings

    /// Saves the calendar settings in place of the ones saved before. Entries that already
    /// exist keep the day they were written for.
    func saveCalendarSettings(_ settings: CalendarSettings) async throws
}
