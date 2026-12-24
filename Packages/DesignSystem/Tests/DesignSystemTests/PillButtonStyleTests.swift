// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

@testable import DesignSystem
import SwiftUI
import Testing

/// A pressed filled button takes the design's pressed accent fill in both schemes.
@MainActor @Test func aPressedFilledButtonIsFilledWithThePressedAccentColour() {
    let fill = PillButtonStyle.fill(of: .filled, isEnabled: true, isPressed: true)
    for scheme in [ColorScheme.light, .dark] {
        #expect(drawn(fill, in: scheme) == Tokens.Theme.Values.accentFillPressed.value(for: scheme))
    }
}

/// A filled button that is not pressed keeps the accent fill.
@MainActor @Test func aFilledButtonThatIsNotPressedIsFilledWithTheAccentColour() {
    let fill = PillButtonStyle.fill(of: .filled, isEnabled: true, isPressed: false)
    for scheme in [ColorScheme.light, .dark] {
        #expect(drawn(fill, in: scheme) == Tokens.Theme.Values.accentFill.value(for: scheme))
    }
}

/// A disabled button keeps the disabled fill, pressed or not.
@MainActor @Test func aDisabledButtonIsFilledWithTheDisabledColourWhenPressed() {
    for variant in [PillButtonStyle.Variant.filled, .tinted] {
        let fill = PillButtonStyle.fill(of: variant, isEnabled: false, isPressed: true)
        #expect(drawn(fill, in: .light) == Tokens.Theme.Values.disabledFill.value(for: .light))
    }
}
