// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import SwiftUI

/// Where the app reads the current moment. A Debug build can fix it with a launch argument,
/// so a screen shows the same dates on every run.
struct AppClock: Sendable {
    private let read: @Sendable () -> Date

    init(_ read: @escaping @Sendable () -> Date) {
        self.read = read
    }

    /// The current moment.
    var now: Date { read() }

    /// The device's clock.
    static let system = AppClock { Date() }

    /// A clock that always reads `moment`.
    static func fixed(_ moment: Date) -> AppClock {
        AppClock { moment }
    }
}

extension EnvironmentValues {
    /// The habits on the device. Nil in previews and tests that set none, and when the app
    /// could not open its database.
    @Entry var habitStore: (any HabitStoring)? = nil

    /// The clock the pages read the current moment from.
    @Entry var clock: AppClock = .system
}
