// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Foundation
import GRDB
import LocalStore
import Testing

@Test func anInMemoryDatabaseRunsEveryMigration() async throws {
    let database = try LocalDatabase.inMemory()
    #expect(try await database.appliedMigrationCount() == 1)
}

@Test func reopeningAFileDatabaseKeepsItsMigrations() async throws {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString).appendingPathExtension("sqlite")
    defer { try? FileManager.default.removeItem(at: url) }
    _ = try LocalDatabase(url: url)
    let reopened = try LocalDatabase(url: url)
    #expect(try await reopened.appliedMigrationCount() == 1)
}
