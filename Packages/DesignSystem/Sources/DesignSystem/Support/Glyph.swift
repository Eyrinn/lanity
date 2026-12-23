// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// One glyph of the design's icon set. Each glyph is named after the SF Symbol it is drawn
/// after, such as `chevron.right`.
///
/// Every component draws its icons through this type, so one place decides where the images
/// come from. Until the design's own glyphs are in the package as template images, each glyph
/// is drawn with the SF Symbol of the same name.
public struct Glyph: Sendable, Hashable {
    /// The name of the glyph, which is also the name of its SF Symbol.
    public let name: String

    public init(_ name: String) {
        self.name = name
    }

    /// The glyph as a template image: it takes the foreground style it is drawn with.
    public var image: Image {
        Image(systemName: name)
    }

    public static let checkmark = Glyph("checkmark")
    public static let chevronLeft = Glyph("chevron.left")
    public static let chevronRight = Glyph("chevron.right")
    public static let gear = Glyph("gear")
    public static let minus = Glyph("minus")
    public static let plus = Glyph("plus")
    public static let trash = Glyph("trash")
    public static let undo = Glyph("arrow.uturn.backward")
    public static let xmark = Glyph("xmark")
}

/// A glyph drawn in a square of the given side.
struct GlyphView: View {
    let glyph: Glyph
    let side: CGFloat

    init(_ glyph: Glyph, side: CGFloat) {
        self.glyph = glyph
        self.side = side
    }

    var body: some View {
        glyph.image
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
    }
}
