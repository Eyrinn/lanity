// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// One glyph of the design's own icon set.
///
/// Each glyph is a vector image in the package's asset catalog, `Glyphs.xcassets`, drawn on a
/// 24-point grid. The catalog marks every image as a template, so a glyph takes the foreground
/// style it is drawn with. A glyph's name is the name of its image in the catalog. Many of these
/// names are also SF Symbol names, such as `chevron.right`, but a glyph is never drawn with that
/// symbol, and its picture can differ from the symbol's: `star` is a four-point sparkle, and the
/// five-point star is `starFive`; `info` is an "i" inside a circle. Other glyphs, such as
/// `github` and `theme`, have the design's own names, which are not SF Symbol names.
///
/// Choose a glyph by its picture in the design, not by the SF Symbol that has the same name.
///
/// Every component draws its icons through this type, so one place decides where the images
/// come from.
public enum Glyph: String, CaseIterable, Sendable {
    case archivebox
    case arrowClockwise = "arrow.clockwise"
    case arrowDown = "arrow.down"
    case arrowUp = "arrow.up"
    case arrowUpArrowDown = "arrow.up.arrow.down"
    case arrowUturnBackward = "arrow.uturn.backward"
    case bell
    case calendar
    case candle
    case checkmark
    case checkmarkCircle = "checkmark.circle"
    case chevronDown = "chevron.down"
    case chevronLeft = "chevron.left"
    case chevronRight = "chevron.right"
    case clock
    case dice
    case doc
    case doorOpen = "door.open"
    case doorOpenPeople = "door.open.people"
    case ellipsis
    case exclamationmarkMagnifyingglass = "exclamationmark.magnifyingglass"
    case facebook
    case faceSmiling = "face.smiling"
    case folder
    case folderMany = "folder.many"
    case gear
    case github
    case handTap = "hand.tap"
    case info
    case line3Horizontal = "line.3.horizontal"
    case magnifyingglass
    case mic
    case minus
    case pencil
    case personBadgeKey = "person.badge.key"
    case personCropCircle = "person.crop.circle"
    case plus
    case questionmarkCircle = "questionmark.circle"
    case squareAndArrowUp = "square.and.arrow.up"
    case star
    case starFive = "star.five"
    case theme
    case trash
    case trayAndArrowDown = "tray.and.arrow.down"
    case wifiSlash = "wifi.slash"
    case world
    case x
    case xmark

    /// The name of the glyph's image in the asset catalog.
    public var name: String { rawValue }

    /// The glyph as a template image from the package's asset catalog. It takes the foreground
    /// style it is drawn with.
    public var image: Image {
        Image(rawValue, bundle: .module)
    }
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
