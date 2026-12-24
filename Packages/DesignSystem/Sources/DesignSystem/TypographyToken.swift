// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import CoreText
import SwiftUI

#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

/// One text style of the design, mapped to a Dynamic Type text style.
///
/// The font has no fixed size: it takes the size of `textStyle` at the current text size
/// setting, so text drawn with it grows and shrinks with that setting. The lines are
/// `lineHeight` times the font size apart at every text size, as the design draws them.
public struct TypographyToken: Sendable, Hashable {
    /// The Dynamic Type text style the size comes from.
    public let textStyle: Font.TextStyle
    /// `.serif` (New York) for display styles, `.default` (San Francisco) for the others.
    public let design: Font.Design
    public let weight: Font.Weight
    /// Extra space between characters, in points: the design's letter spacing. It is the
    /// only space added between characters, because the modifier takes off the tracking
    /// that the system adds to its fonts by size.
    public let tracking: CGFloat
    /// The distance from one line to the next, as a ratio of the font size.
    public let lineHeight: CGFloat

    public init(
        textStyle: Font.TextStyle,
        design: Font.Design,
        weight: Font.Weight,
        tracking: CGFloat,
        lineHeight: CGFloat
    ) {
        self.textStyle = textStyle
        self.design = design
        self.weight = weight
        self.tracking = tracking
        self.lineHeight = lineHeight
    }

    /// The font, sized by Dynamic Type.
    public var font: Font {
        .system(textStyle, design: design, weight: weight)
    }

    /// The space to add to the font's own line height so that the lines are `lineHeight`
    /// times `pointSize` apart. It is never negative: a font whose own lines are farther apart
    /// keeps its own spacing.
    static func extraLineSpacing(pointSize: CGFloat, fontLineHeight: CGFloat, lineHeight: CGFloat) -> CGFloat {
        max(0, pointSize * lineHeight - fontLineHeight)
    }

    /// The space to add between the lines at a text size.
    func extraLineSpacing(at size: DynamicTypeSize) -> CGFloat {
        #if canImport(UIKit)
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
        var descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: uiTextStyle, compatibleWith: traits)
        if design == .serif, let serif = descriptor.withDesign(.serif) {
            descriptor = serif
        }
        let font = UIFont(descriptor: descriptor, size: 0)
        return Self.extraLineSpacing(pointSize: font.pointSize, fontLineHeight: font.lineHeight, lineHeight: lineHeight)
        #else
        // A Mac has no Dynamic Type, so no space is added there. The token catalog that
        // `render-token-catalog` draws on a Mac shows each style at its font's own line
        // height, not at the design's: only an iPhone shows the design's line heights.
        return 0
        #endif
    }

    /// The tracking that the system adds to every character of `font`, in points. The font
    /// holds it in a table by size, and the system adds it when it lays out the text. It is
    /// the difference between the advance the system gives a glyph and the advance that the
    /// font file holds for that glyph.
    static func systemTracking(of font: CTFont) -> CGFloat {
        var character = UniChar(UInt8(ascii: "n"))
        var glyph: CGGlyph = 0
        guard CTFontGetGlyphsForCharacters(font, &character, &glyph, 1) else { return 0 }
        let laidOut = CGFloat(CTFontGetAdvancesForGlyphs(font, .horizontal, &glyph, nil, 1))
        let graphicsFont = CTFontCopyGraphicsFont(font, nil)
        var units: Int32 = 0
        guard graphicsFont.getGlyphAdvances(glyphs: &glyph, count: 1, advances: &units) else { return 0 }
        return laidOut - CGFloat(units) * CTFontGetSize(font) / CGFloat(graphicsFont.unitsPerEm)
    }

    /// The tracking that the system adds to every character of this style's font at a text
    /// size, in points.
    func systemTracking(at size: DynamicTypeSize) -> CGFloat {
        #if canImport(UIKit)
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
        var descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: uiTextStyle, compatibleWith: traits)
        if design == .serif, let serif = descriptor.withDesign(.serif) {
            descriptor = serif
        }
        return Self.systemTracking(of: UIFont(descriptor: descriptor, size: 0) as CTFont)
        #else
        // A Mac has no Dynamic Type, so the font has the style's one size there.
        var descriptor = NSFontDescriptor.preferredFontDescriptor(forTextStyle: nsTextStyle)
        if design == .serif, let serif = descriptor.withDesign(.serif) {
            descriptor = serif
        }
        guard let font = NSFont(descriptor: descriptor, size: 0) else { return 0 }
        return Self.systemTracking(of: font as CTFont)
        #endif
    }

    #if canImport(UIKit)
    private var uiTextStyle: UIFont.TextStyle {
        switch textStyle {
        case .largeTitle: .largeTitle
        case .title: .title1
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .callout: .callout
        case .footnote: .footnote
        case .caption: .caption1
        case .caption2: .caption2
        default: .body
        }
    }
    #else
    private var nsTextStyle: NSFont.TextStyle {
        switch textStyle {
        case .largeTitle: .largeTitle
        case .title: .title1
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .callout: .callout
        case .footnote: .footnote
        case .caption: .caption1
        case .caption2: .caption2
        default: .body
        }
    }
    #endif
}

extension View {
    /// Draws the text in this view with a text style of the design: its font, its tracking
    /// and its line height, at the current text size.
    public func typography(_ token: TypographyToken) -> some View {
        modifier(TypographyModifier(token: token))
    }
}

/// Sets the font and the letter spacing of a text style, and adds the space between the lines
/// that the design's line height asks for: between each two lines, and half of it above the
/// first line and below the last, so a text of one line is as high as the design draws it too.
/// The system adds its own tracking to its fonts by size, and the design has none, so the
/// modifier takes that tracking off and the design's letter spacing is the only spacing left.
private struct TypographyModifier: ViewModifier {
    let token: TypographyToken
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        let extra = token.extraLineSpacing(at: dynamicTypeSize)
        content
            .font(token.font)
            .tracking(token.tracking - token.systemTracking(at: dynamicTypeSize))
            .lineSpacing(extra)
            .padding(.vertical, extra / 2)
    }
}
