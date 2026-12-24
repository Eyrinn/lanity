// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import CoreText
@testable import DesignSystem
import SwiftUI
import Testing

#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

@Test func everyTextStyleCarriesALineHeightOfTheDesign() {
    for token in Tokens.Typography.all {
        #expect(token.value.lineHeight >= 1, "\(token.name)")
    }
}

@Test func theDisplayTitleLinesAre34PointsApartAtTheDefaultSize() {
    let token = Tokens.Typography.displayTitle
    // A 28-point font whose own lines are 33 points apart needs 1 more point between them.
    let extra = TypographyToken.extraLineSpacing(pointSize: 28, fontLineHeight: 33, lineHeight: token.lineHeight)
    #expect(abs(33 + extra - 34) < 0.01)
}

@Test func theLineSpacingGrowsWithTheTextSize() {
    let token = Tokens.Typography.iOSSubheadline
    let atDefault = TypographyToken.extraLineSpacing(pointSize: 15, fontLineHeight: 18, lineHeight: token.lineHeight)
    let atLargest = TypographyToken.extraLineSpacing(pointSize: 30, fontLineHeight: 36, lineHeight: token.lineHeight)
    #expect(atLargest > atDefault)
}

@Test func aFontWhoseOwnLinesAreFartherApartKeepsItsSpacing() {
    #expect(TypographyToken.extraLineSpacing(pointSize: 15, fontLineHeight: 22, lineHeight: 1.3333) == 0)
}

@MainActor @Test(arguments: [Tokens.Typography.iOSSubheadline, Tokens.Typography.iOSBody])
func aStyleWithNoLetterSpacingDrawsTheTextAsWideAsItsFontWithNoTrackingAtAll(_ token: TypographyToken) {
    let text = "Lanity grows one piece at a time."
    let renderer = ImageRenderer(content: Text(text).typography(token).fixedSize())
    renderer.scale = 4
    let drawn = renderer.cgImage.map { CGFloat($0.width) / renderer.scale }
    let expected = untrackedWidth(of: text, in: systemFont(of: token.textStyle))
    #expect(drawn.map { abs($0 - expected) < 0.5 } == true, "drawn \(String(describing: drawn)), expected \(expected)")
}

/// The regular system font at the size of a text style, at the default text size.
private func systemFont(of style: Font.TextStyle) -> CTFont {
    #if canImport(UIKit)
    let traits = UITraitCollection(preferredContentSizeCategory: .large)
    let size = UIFont.preferredFont(forTextStyle: style == .body ? .body : .subheadline, compatibleWith: traits).pointSize
    #else
    let size = NSFont.preferredFont(forTextStyle: style == .body ? .body : .subheadline).pointSize
    #endif
    return CTFontCreateUIFontForLanguage(.system, size, nil)!
}

/// The width of `text` in `font` with the font's kerning and no tracking at all. CoreText lays
/// out every glyph with the tracking the system font adds at its size. That tracking is the
/// gap between the advances CoreText gives the glyphs and the advances the font file holds,
/// so it is taken off the width CoreText lays out.
private func untrackedWidth(of text: String, in font: CTFont) -> CGFloat {
    let attributes = [NSAttributedString.Key(kCTFontAttributeName as String): font]
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
    let laidOut = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
    let characters = Array(text.utf16)
    var glyphs = [CGGlyph](repeating: 0, count: characters.count)
    CTFontGetGlyphsForCharacters(font, characters, &glyphs, characters.count)
    let tracked = CGFloat(CTFontGetAdvancesForGlyphs(font, .horizontal, glyphs, nil, characters.count))
    let graphicsFont = CTFontCopyGraphicsFont(font, nil)
    var units = [Int32](repeating: 0, count: characters.count)
    _ = graphicsFont.getGlyphAdvances(glyphs: glyphs, count: characters.count, advances: &units)
    let untracked = CGFloat(units.reduce(0, +)) * CTFontGetSize(font) / CGFloat(graphicsFont.unitsPerEm)
    return laidOut - (tracked - untracked)
}
