// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

@testable import DesignSystem
import SwiftUI
import Testing

/// The colour as SwiftUI draws it in one colour scheme, as `0xRRGGBBAA`.
///
/// It runs on the main actor: SwiftUI resolves a platform colour there, and off it the call
/// can wait forever.
@MainActor func drawn(_ color: Color, in scheme: ColorScheme) -> UInt32 {
    var environment = EnvironmentValues()
    environment.colorScheme = scheme
    let resolved = color.resolve(in: environment)
    func byte(_ value: Float) -> UInt32 { UInt32((min(max(value, 0), 1) * 255).rounded()) }
    return byte(resolved.red) << 24 | byte(resolved.green) << 16 | byte(resolved.blue) << 8
        | byte(resolved.opacity)
}

@MainActor @Test func aThemeColorIsDrawnWithItsLightValueInLightAndItsDarkValueInDark() {
    let color = ThemeColor(light: 0x95A7_8DFF, dark: 0x9E76_823D)
    #expect(drawn(color.color, in: .light) == 0x95A7_8DFF)
    #expect(drawn(color.color, in: .dark) == 0x9E76_823D)
}

@Test func aThemeColorGivesTheValueOfEachScheme() {
    let color = ThemeColor(light: 0x0102_03FF, dark: 0x0405_0680)
    #expect(color.value(for: .light) == 0x0102_03FF)
    #expect(color.value(for: .dark) == 0x0405_0680)
}
