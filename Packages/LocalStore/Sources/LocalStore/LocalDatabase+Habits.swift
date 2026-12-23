// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import GRDB

extension LocalDatabase: HabitStoring {
    // MARK: Reads

    public func habits() async throws -> [HabitSnapshot] {
        try await writer.read { try Self.snapshots($0) }
    }

    public func habitUpdates() -> AsyncThrowingStream<[HabitSnapshot], any Error> {
        let observation = ValueObservation.tracking { try Self.snapshots($0) }
        let writer = writer
        return AsyncThrowingStream { continuation in
            let cancellable = observation.start(
                in: writer,
                scheduling: .task,
                onError: { continuation.finish(throwing: $0) },
                onChange: { continuation.yield($0) })
            continuation.onTermination = { _ in cancellable.cancel() }
        }
    }

    /// Every habit with its rules, entries and reminders, in `position` order.
    static func snapshots(_ db: Database) throws -> [HabitSnapshot] {
        let habits = try HabitRecord.order(Column("position"), Column("createdAt")).fetchAll(db)
        let rules = try Dictionary(grouping: HabitRuleRecord.fetchAll(db), by: \.habitId)
        let entries = try Dictionary(
            grouping: EntryRecord.order(Column("day"), Column("recordedAt")).fetchAll(db),
            by: \.habitId)
        let reminders = try Dictionary(
            grouping: ReminderRecord.order(Column("minuteOfDay")).fetchAll(db),
            by: \.habitId)
        return try habits.map { record in
            HabitSnapshot(
                habit: record.habit,
                history: HabitHistory(rules: try (rules[record.id] ?? []).map { try $0.rule() },
                                      entries: try (entries[record.id] ?? []).map { try $0.entry() }),
                reminders: try (reminders[record.id] ?? []).map { try $0.reminder() })
        }
    }

    // MARK: Habits

    public func createHabit(_ draft: HabitDraft, on day: Day,
                            at moment: Date) async throws -> Habit.ID {
        try await writer.write { db in
            let habit = Habit(id: UUID(), name: draft.name, emoji: draft.emoji, unit: draft.unit,
                              position: try Self.nextPosition(db), createdAt: moment,
                              remindersEnabled: draft.remindersEnabled)
            try HabitRecord(habit).insert(db)
            try HabitRuleRecord(habitId: habit.id,
                                rule: HabitRule(effectiveDay: day, goals: draft.goals)).insert(db)
            try Self.replaceReminders(of: habit.id, with: draft.reminders, db)
            return habit.id
        }
    }

    public func updateHabit(_ id: Habit.ID, to draft: HabitDraft, on day: Day) async throws {
        try await writer.write { db in
            var record = try Self.habitRecord(id, db)
            record.name = draft.name
            record.emoji = draft.emoji
            record.unit = draft.unit
            record.remindersEnabled = draft.remindersEnabled
            try record.update(db)
            try Self.replaceReminders(of: id, with: draft.reminders, db)
            // The day can move back, after a later day boundary or a move to a time zone to
            // the west. A rule saved for a later day is older than this save, so it goes,
            // and this save is in force from `day` on.
            try HabitRuleRecord
                .filter(Column("habitId") == id && Column("effectiveDay") > day.ordinal)
                .deleteAll(db)
            if try Self.history(of: id, db).rule(on: day)?.goals != draft.goals {
                // The primary key is the habit and the day, so a rule already effective on
                // `day` is replaced rather than joined by a second one.
                try HabitRuleRecord(habitId: id, rule: HabitRule(effectiveDay: day, goals: draft.goals))
                    .upsert(db)
            }
        }
    }

    public func reorderHabits(_ ids: [Habit.ID]) async throws {
        try await writer.write { db in
            let records = try HabitRecord.order(Column("position"), Column("createdAt")).fetchAll(db)
            let active = records.filter { $0.archivedAt == nil }
            guard ids.count == active.count, Set(ids) == Set(active.map(\.id)) else {
                throw HabitWriteError.orderMismatch
            }
            // The archived habits keep their order after the active ones, so no two
            // habits share a position.
            let archived = records.filter { $0.archivedAt != nil }.map(\.id)
            for (position, id) in (ids + archived).enumerated() {
                try db.execute(sql: "UPDATE habit SET position = ? WHERE id = ?",
                               arguments: [position, id])
            }
        }
    }

    public func archiveHabit(_ id: Habit.ID, at moment: Date) async throws {
        try await writer.write { db in
            var record = try Self.habitRecord(id, db)
            guard record.archivedAt == nil else { return }
            record.archivedAt = moment
            try record.update(db)
        }
    }

    public func restoreHabit(_ id: Habit.ID) async throws {
        try await writer.write { db in
            var record = try Self.habitRecord(id, db)
            guard record.archivedAt != nil else { return }
            record.archivedAt = nil
            record.position = try Self.nextPosition(db)
            try record.update(db)
        }
    }

    public func deleteHabit(_ id: Habit.ID) async throws {
        try await writer.write { db in
            // The foreign keys delete the habit's rules, entries and reminders with it.
            guard try HabitRecord.deleteOne(db, key: id) else {
                throw HabitWriteError.habitNotFound
            }
        }
    }

    // MARK: Values

    public func recordStep(for id: Habit.ID, on day: Day, at moment: Date) async throws {
        try await writeEntry(for: id, on: day, at: moment, kind: .tap) { history in
            try history.stepDelta(on: day)
        }
    }

    public func correctDay(_ day: Day, for id: Habit.ID, to value: Int,
                           at moment: Date) async throws {
        try await writeEntry(for: id, on: day, at: moment, kind: .correction) { history in
            try history.correctionDelta(on: day, to: value)
        }
    }

    public func backfillDay(_ day: Day, for id: Habit.ID, to value: Int, today: Day,
                            at moment: Date) async throws {
        try await writeEntry(for: id, on: day, at: moment, kind: .backfill) { history in
            try history.backfillDelta(on: day, to: value, today: today)
        }
    }

    /// Reads the habit's history and writes one entry with the delta `delta` returns, in
    /// one transaction, so no other write can change the day's value in between. A delta
    /// that `HabitHistory` refuses throws its `HabitWriteError` and writes nothing.
    private func writeEntry(for id: Habit.ID, on day: Day, at moment: Date, kind: Entry.Kind,
                            delta: @escaping @Sendable (HabitHistory) throws -> Int) async throws {
        try await writer.write { db in
            _ = try Self.habitRecord(id, db)
            let entry = Entry(id: UUID(), day: day, delta: try delta(Self.history(of: id, db)),
                              recordedAt: moment, kind: kind)
            try EntryRecord(habitId: id, entry: entry).insert(db)
        }
    }

    // MARK: Calendar settings

    public func calendarSettings() async throws -> CalendarSettings {
        try await writer.read { db in
            try CalendarSettingsRecord.fetchOne(db)?.settings()
        } ?? CalendarSettings.defaults(for: .current)
    }

    public func saveCalendarSettings(_ settings: CalendarSettings) async throws {
        // Entries store the day they count for, so a new day boundary moves none of them.
        try await writer.write { db in
            try CalendarSettingsRecord(settings).upsert(db)
        }
    }

    // MARK: Helpers

    private static func habitRecord(_ id: Habit.ID, _ db: Database) throws -> HabitRecord {
        guard let record = try HabitRecord.fetchOne(db, key: id) else {
            throw HabitWriteError.habitNotFound
        }
        return record
    }

    private static func history(of id: Habit.ID, _ db: Database) throws -> HabitHistory {
        let rules = try HabitRuleRecord.filter(Column("habitId") == id).fetchAll(db)
        let entries = try EntryRecord.filter(Column("habitId") == id).fetchAll(db)
        return HabitHistory(rules: try rules.map { try $0.rule() },
                            entries: try entries.map { try $0.entry() })
    }

    /// The position after every habit, so a new or restored habit comes last.
    private static func nextPosition(_ db: Database) throws -> Int {
        try Int.fetchOne(db, sql: "SELECT MAX(position) + 1 FROM habit") ?? 0
    }

    private static func replaceReminders(of id: Habit.ID, with reminders: [ReminderTime],
                                         _ db: Database) throws {
        try ReminderRecord.filter(Column("habitId") == id).deleteAll(db)
        for reminder in reminders {
            try ReminderRecord(habitId: id, reminder: reminder).insert(db)
        }
    }
}
