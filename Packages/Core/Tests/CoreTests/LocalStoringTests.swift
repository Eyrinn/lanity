// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Testing

private struct FixedStore: LocalStoring {
    let count: Int
    func appliedMigrationCount() async throws -> Int { count }
}

@Test func aStoreReportsItsMigrations() async throws {
    let store: any LocalStoring = FixedStore(count: 1)
    #expect(try await store.appliedMigrationCount() == 1)
}
