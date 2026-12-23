// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI
import Testing

#if canImport(UIKit)
import UIKit
#endif

@MainActor @Test func aThemeTokenIsDrawnInItsLightValueInLightAndInItsDarkValueInDark() {
    let values = Tokens.Theme.Values.textPrimary
    #expect(values.light != values.dark)
    #expect(drawn(Tokens.Theme.textPrimary, in: .light) == values.light)
    #expect(drawn(Tokens.Theme.textPrimary, in: .dark) == values.dark)
}

@MainActor @Test func everyThemeColorHasADifferentValueInLightAndInDark() {
    #expect(!Tokens.Theme.all.isEmpty)
    for token in Tokens.Theme.all {
        #expect(token.value.light != token.value.dark, "\(token.name) is the same in both themes")
        #expect(drawn(token.value.color, in: .light) == token.value.light, "\(token.name) in light")
        #expect(drawn(token.value.color, in: .dark) == token.value.dark, "\(token.name) in dark")
    }
}

@Test func displayStylesUseTheSerifDesignAndTheOthersTheSystemFont() {
    #expect(!Tokens.Typography.all.isEmpty)
    for token in Tokens.Typography.all {
        let expected: Font.Design = token.name.hasPrefix("Display/") ? .serif : .default
        #expect(token.value.design == expected, "\(token.name)")
    }
}

@Test func spacingAndRadiiArePositive() {
    #expect(!Tokens.Dimension.all.isEmpty)
    for token in Tokens.Dimension.all {
        #expect(token.value > 0, "\(token.name)")
    }
}

#if canImport(UIKit)
/// The UIKit text style that has the same Dynamic Type metrics as a SwiftUI text style.
private func uiTextStyle(_ style: Font.TextStyle) -> UIFont.TextStyle? {
    switch style {
    case .largeTitle: .largeTitle
    case .title: .title1
    case .title2: .title2
    case .title3: .title3
    case .headline: .headline
    case .subheadline: .subheadline
    case .body: .body
    case .callout: .callout
    case .footnote: .footnote
    case .caption: .caption1
    case .caption2: .caption2
    default: nil
    }
}

@Test func everyTextStyleIsLargerAtTheLargestTextSizeThanAtTheDefault() throws {
    let standard = UITraitCollection(preferredContentSizeCategory: .large)
    let largest = UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge)
    for token in Tokens.Typography.all {
        let style = try #require(uiTextStyle(token.value.textStyle), "\(token.name)")
        let atDefault = UIFont.preferredFont(forTextStyle: style, compatibleWith: standard).pointSize
        let atLargest = UIFont.preferredFont(forTextStyle: style, compatibleWith: largest).pointSize
        #expect(atLargest > atDefault, "\(token.name): \(atDefault) pt, then \(atLargest) pt")
    }
}
#endif
