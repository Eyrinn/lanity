// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import GRDB

/// The app's SQLite database. Every schema change is an explicit migration step in
/// `LocalDatabase.migrator`, covered by a migration test.
public final class LocalDatabase: LocalStoring {
    private let writer: any DatabaseWriter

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
        return migrator
    }
}
