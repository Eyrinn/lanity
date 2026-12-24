// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Foundation
import Observation
import SwiftUI

/// The preferences of the app that the habit store does not keep. They are kept in
/// `UserDefaults`, so they survive a restart.
@MainActor
@Observable
final class AppSettings {
    /// The colours the app is drawn in.
    enum Theme: String, CaseIterable, Sendable {
        case light
        case dark
        /// The appearance the device is set to.
        case system

        /// The colour scheme to force on the app, or nil to follow the device.
        var colorScheme: ColorScheme? {
            switch self {
            case .light: .light
            case .dark: .dark
            case .system: nil
            }
        }
    }

    /// The theme the user chose. System until the user chooses another one.
    var theme: Theme {
        didSet { defaults.set(theme.rawValue, forKey: Self.themeKey) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    static let themeKey = "theme"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        theme = defaults.string(forKey: Self.themeKey).flatMap(Theme.init(rawValue:)) ?? .system
    }
}
