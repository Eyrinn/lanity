// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Foundation
import GRDB
@testable import LocalStore
import Testing

/// The number of migrations `LocalDatabase.migrator` registers.
private let latestMigrationCount = 3

@Test func anInMemoryDatabaseRunsEveryMigration() async throws {
    let database = try LocalDatabase.inMemory()
    #expect(try await database.appliedMigrationCount() == latestMigrationCount)
}

@Test func reopeningAFileDatabaseKeepsItsMigrations() async throws {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString).appendingPathExtension("sqlite")
    defer { try? FileManager.default.removeItem(at: url) }
    _ = try LocalDatabase(url: url)
    let reopened = try LocalDatabase(url: url)
    #expect(try await reopened.appliedMigrationCount() == latestMigrationCount)
}

@Test func anEmptyDatabaseMigratesToTheHabitAndSettingsTables() throws {
    let queue = try DatabaseQueue()
    try LocalDatabase.migrator.migrate(queue)
    try queue.read { db in
        #expect(try LocalDatabase.migrator.hasCompletedMigrations(db))
        for table in ["habit", "habit_rule", "entry", "reminder", "calendar_settings"] {
            #expect(try db.tableExists(table), "table \(table) is missing")
        }
        for table in ["habit_rule", "entry", "reminder"] {
            let keys = try db.foreignKeys(on: table)
            #expect(keys.count == 1)
            #expect(keys.first?.destinationTable == "habit")
        }
        #expect(try db.indexes(on: "entry").contains { $0.columns == ["habitId", "day"] })
        #expect(try db.primaryKey("habit_rule").columns == ["habitId", "effectiveDay"])
    }
}

@Test func aDatabaseAtTheFirstSchemaMigratesToTheHabitTables() throws {
    let queue = try DatabaseQueue()
    try LocalDatabase.migrator.migrate(queue, upTo: "v1")
    #expect(try queue.read { try $0.tableExists("habit") } == false)
    try LocalDatabase.migrator.migrate(queue)
    #expect(try queue.read { try $0.tableExists("habit") })
}

@Test func aDatabaseWithHabitsMigratesToTheSettingsTable() throws {
    let queue = try DatabaseQueue()
    try LocalDatabase.migrator.migrate(queue, upTo: "v2")
    #expect(try queue.read { try $0.tableExists("calendar_settings") } == false)
    try LocalDatabase.migrator.migrate(queue)
    #expect(try queue.read { try $0.tableExists("calendar_settings") })
}
