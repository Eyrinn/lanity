// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import LocalStore
import OSLog
import SwiftUI

/// The composition root: it opens the database, makes the app settings, and passes both
/// and the clock to the pages through the environment.
@main
struct LanityApp: App {
    private let launch: LaunchOptions
    private let store: (any HabitStoring)?
    private let clock: AppClock
    @State private var settings = AppSettings()

    init() {
        let launch = LaunchOptions.current
        self.launch = launch
        store = Self.openStore(for: launch)
        clock = launch.now.map(AppClock.fixed) ?? .system
    }

    var body: some Scene {
        WindowGroup {
            RootView(startPage: launch.startPage, sheet: launch.sheet)
                .environment(\.habitStore, store)
                .environment(\.clock, clock)
                .environment(settings)
                .preferredColorScheme(settings.theme.colorScheme)
                .task { await seedDemoHabits() }
        }
    }

    private static let logger = Logger(subsystem: "app.lanity.ios", category: "database")

    /// The database file in Application Support, or a database in memory when a Debug launch
    /// asked for a seed. Nil when the database cannot be opened.
    private static func openStore(for launch: LaunchOptions) -> (any HabitStoring)? {
        do {
            if launch.seed != nil {
                return try LocalDatabase.inMemory()
            }
            let folder = try FileManager.default.url(for: .applicationSupportDirectory,
                                                     in: .userDomainMask,
                                                     appropriateFor: nil, create: true)
            return try LocalDatabase(url: folder.appending(path: "Lanity.sqlite"))
        } catch {
            logger.error("The database could not be opened: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    /// Fills the database in memory with the synthetic habits when a Debug launch asked for
    /// `-seed demo`. Does nothing otherwise.
    private func seedDemoHabits() async {
        #if DEBUG
        guard launch.seed == .demo, let store else { return }
        do {
            let moment = clock.now
            let today = try await store.calendarSettings().day(of: moment, in: .current)
            try await DemoHabits.add(to: store, today: today, at: moment)
        } catch {
            Self.logger.error("The demo habits could not be added: \(String(describing: error), privacy: .public)")
        }
        #endif
    }
}
