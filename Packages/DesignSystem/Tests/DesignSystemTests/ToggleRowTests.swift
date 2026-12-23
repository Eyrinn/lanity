// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

@testable import DesignSystem
import SwiftUI
import Testing

// The rows have no title, so that only the switch covers whole pixels. The dark scheme is
// used because the dark `toggle/off` is opaque, and only opaque colours are read back whole.

/// The colours of a toggle row with no title, drawn in the dark scheme.
@MainActor private func switchPixels(isOn: Bool, isEnabled: Bool = true) throws -> [UInt32] {
    let row = ToggleRow("", isOn: .constant(isOn))
        .disabled(!isEnabled)
        .environment(\.colorScheme, .dark)
    return try coveredPixels(of: row, width: 320)
}

/// The colour of a token in the dark scheme, as `0xRRGGBB`.
private func dark(_ token: ThemeColor) -> UInt32 {
    token.value(for: .dark) >> 8
}

/// A switch that is off draws its track in the off colour and its knob in the knob colour.
@MainActor @Test func aToggleRowThatIsOffDrawsItsTrackAndKnobInTheToggleColours() throws {
    let pixels = try switchPixels(isOn: false)
    #expect(pixels.contains { isNear($0, dark(Tokens.Theme.Values.toggleOff)) })
    #expect(pixels.contains { isNear($0, dark(Tokens.Theme.Values.toggleKnob)) })
    #expect(!pixels.contains { isNear($0, dark(Tokens.Theme.Values.toggleOn)) })
}

/// A switch that is on draws its track in the on colour and its knob in the knob colour.
@MainActor @Test func aToggleRowThatIsOnDrawsItsTrackAndKnobInTheToggleColours() throws {
    let pixels = try switchPixels(isOn: true)
    #expect(pixels.contains { isNear($0, dark(Tokens.Theme.Values.toggleOn)) })
    #expect(pixels.contains { isNear($0, dark(Tokens.Theme.Values.toggleKnob)) })
    #expect(!pixels.contains { isNear($0, dark(Tokens.Theme.Values.toggleOff)) })
}

/// A disabled switch keeps its knob, and its track no longer shows the on colour.
@MainActor @Test func aDisabledToggleRowDrawsNoOnColour() throws {
    let pixels = try switchPixels(isOn: true, isEnabled: false)
    #expect(pixels.contains { isNear($0, dark(Tokens.Theme.Values.toggleKnob)) })
    #expect(!pixels.contains { isNear($0, dark(Tokens.Theme.Values.toggleOn)) })
}
