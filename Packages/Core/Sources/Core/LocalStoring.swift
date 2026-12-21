// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

/// The app's local storage, as the app sees it. `LocalStore` implements it with GRDB;
/// `Core` never imports a storage library.
public protocol LocalStoring: Sendable {
    /// The number of schema migrations applied to the store.
    func appliedMigrationCount() async throws -> Int
}
