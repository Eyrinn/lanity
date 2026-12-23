// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// One text style of the design, mapped to a Dynamic Type text style.
///
/// The font has no fixed size: it takes the size of `textStyle` at the current text size
/// setting, so text drawn with it grows and shrinks with that setting. The line height is the
/// text style's own.
public struct TypographyToken: Sendable, Hashable {
    /// The Dynamic Type text style the size and the line height come from.
    public let textStyle: Font.TextStyle
    /// `.serif` (New York) for display styles, `.default` (San Francisco) for the others.
    public let design: Font.Design
    public let weight: Font.Weight
    /// Extra space between characters, in points.
    public let tracking: CGFloat

    public init(textStyle: Font.TextStyle, design: Font.Design, weight: Font.Weight, tracking: CGFloat) {
        self.textStyle = textStyle
        self.design = design
        self.weight = weight
        self.tracking = tracking
    }

    /// The font, sized by Dynamic Type.
    public var font: Font {
        .system(textStyle, design: design, weight: weight)
    }
}

extension View {
    /// Draws the text in this view with a text style of the design: its font and its tracking.
    public func typography(_ token: TypographyToken) -> some View {
        font(token.font).tracking(token.tracking)
    }
}
