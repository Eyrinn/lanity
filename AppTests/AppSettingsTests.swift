// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Foundation
@testable import Lanity
import SwiftUI
import Testing

/// A preferences store of its own for each test, so no test reads another's values.
private func freshDefaults() -> UserDefaults {
    let name = "AppSettingsTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@MainActor
@Test func theThemeFollowsTheSystemUntilTheUserChoosesOne() {
    let settings = AppSettings(defaults: freshDefaults())
    #expect(settings.theme == .system)
    #expect(settings.theme.colorScheme == nil)
}

@MainActor
@Test func theChosenThemeSurvivesARestart() {
    let defaults = freshDefaults()
    AppSettings(defaults: defaults).theme = .dark
    #expect(AppSettings(defaults: defaults).theme == .dark)
}

@Test func eachThemeForcesItsColourScheme() {
    #expect(AppSettings.Theme.light.colorScheme == .light)
    #expect(AppSettings.Theme.dark.colorScheme == .dark)
}
