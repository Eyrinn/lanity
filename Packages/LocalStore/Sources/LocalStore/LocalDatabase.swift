// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import GRDB

/// The app's SQLite database. Every schema change is an explicit migration step in
/// `LocalDatabase.migrator`, covered by a migration test.
public final class LocalDatabase: LocalStoring {
    let writer: any DatabaseWriter

    /// Opens the database at `url`, creating it when it does not exist, and migrates it.
    public convenience init(url: URL) throws {
        try self.init(writer: DatabaseQueue(path: url.path))
    }

    /// A database that lives in memory only, for tests and previews.
    public static func inMemory() throws -> LocalDatabase {
        try LocalDatabase(writer: DatabaseQueue())
    }

    init(writer: any DatabaseWriter) throws {
        self.writer = writer
        try Self.migrator.migrate(writer)
    }

    public func appliedMigrationCount() async throws -> Int {
        try await writer.read { db in try Self.migrator.appliedMigrations(db).count }
    }

    static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("v1") { db in
            // The first schema. It records only when the store was created; product
            // tables come with the features that need them.
            try db.create(table: "store_info") { t in
                t.primaryKey("id", .integer, onConflict: .replace)
                t.column("createdAt", .datetime).notNull()
            }
            try db.execute(sql: "INSERT INTO store_info (id, createdAt) VALUES (1, ?)",
                           arguments: [Date()])
        }
        migrator.registerMigration("v2") { db in
            // Habits, the versions of their goals, their entries and their reminder times.
            // A day is stored as its number of days from 1970-01-01 (`Day.ordinal`), so
            // days sort and compare as integers. Deleting a habit deletes every row that
            // belongs to it.
            try db.create(table: "habit") { t in
                t.primaryKey("id", .blob)
                t.column("name", .text).notNull()
                t.column("emoji", .text).notNull()
                t.column("unit", .text).notNull()
                t.column("position", .integer).notNull()
                t.column("createdAt", .datetime).notNull()
                t.column("archivedAt", .datetime)
                t.column("remindersEnabled", .boolean).notNull()
            }
            try db.create(table: "habit_rule") { t in
                t.belongsTo("habit", onDelete: .cascade, indexed: false).notNull()
                t.column("effectiveDay", .integer).notNull()
                t.column("dailyGoal", .integer).notNull().check { $0 >= 1 }
                t.column("step", .integer).notNull().check { $0 >= 1 }
                // One bit per weekday: bit 0 is Sunday, bit 6 is Saturday.
                t.column("weekdays", .integer).notNull().check { $0 >= 1 && $0 <= 127 }
                t.column("weeklyQuota", .integer).notNull().check { $0 >= 1 && $0 <= 7 }
                // Null while the user has set no monthly goal.
                t.column("monthlyGoal", .integer).check { $0 == nil || $0 >= 1 }
                // At most one rule per habit and day; its index serves lookups by day.
                t.primaryKey(["habitId", "effectiveDay"])
            }
            try db.create(table: "entry") { t in
                t.primaryKey("id", .blob)
                t.belongsTo("habit", onDelete: .cascade, indexed: false).notNull()
                t.column("day", .integer).notNull()
                t.column("delta", .integer).notNull()
                t.column("recordedAt", .datetime).notNull()
                t.column("kind", .text).notNull()
                    .check { ["tap", "correction", "backfill"].contains($0) }
            }
            try db.create(index: "entry_on_habitId_day", on: "entry", columns: ["habitId", "day"])
            try db.create(table: "reminder") { t in
                t.belongsTo("habit", onDelete: .cascade, indexed: false).notNull()
                t.column("minuteOfDay", .integer).notNull().check { $0 >= 0 && $0 <= 1439 }
                // A time is kept once per habit.
                t.primaryKey(["habitId", "minuteOfDay"])
            }
        }
        migrator.registerMigration("v3") { db in
            // The calendar settings: when a new day starts and which day starts the week.
            // The table holds at most one row, with id 1. With no row, the store reads the
            // defaults for the device's calendar.
            try db.create(table: "calendar_settings") { t in
                t.primaryKey("id", .integer).check { $0 == 1 }
                t.column("dayBoundaryHour", .integer).notNull()
                    .check { $0 >= 0 && $0 <= CalendarSettings.latestDayBoundaryHour }
                // `Weekday.rawValue`: 1 is Sunday, 7 is Saturday.
                t.column("firstWeekday", .integer).notNull().check { $0 >= 1 && $0 <= 7 }
            }
        }
        return migrator
    }
}
