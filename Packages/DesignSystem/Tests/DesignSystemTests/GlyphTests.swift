// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

@testable import DesignSystem
import Foundation
import Testing

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Every glyph comes from the package's own asset catalog, and it is a template image, so it
/// takes the colour each component draws it with.
@Test(arguments: Glyph.allCases)
func theGlyphIsATemplateImageInThePackage(_ glyph: Glyph) throws {
    #if canImport(UIKit)
    let image = try #require(UIImage(named: glyph.name, in: .module, with: nil))
    #expect(image.renderingMode == .alwaysTemplate)
    #elseif canImport(AppKit)
    let image = try #require(Bundle.module.image(forResource: glyph.name))
    #expect(image.isTemplate)
    #endif
}

/// A glyph is drawn on the design's 24-point grid.
@Test(arguments: Glyph.allCases)
func theGlyphIsDrawnOnA24PointGrid(_ glyph: Glyph) throws {
    #if canImport(UIKit)
    let image = try #require(UIImage(named: glyph.name, in: .module, with: nil))
    #elseif canImport(AppKit)
    let image = try #require(Bundle.module.image(forResource: glyph.name))
    #endif
    #expect(image.size == CGSize(width: 24, height: 24))
}
