// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

// Draws the token catalog in the light and the dark appearance, side by side, into one PNG
// at the path given as the only argument. With `--components` before the path, it draws the
// component catalog instead: every shared component and every glyph.
//
//     swift run --package-path Packages/DesignSystem render-token-catalog catalog.png
//     swift run --package-path Packages/DesignSystem render-token-catalog --components components.png

import DesignSystem
import Foundation
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// The width of one appearance, in points: the width of an iPhone screen.
let pageWidth: CGFloat = 393

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("render-token-catalog: \(message)\n".utf8))
    exit(1)
}

var arguments = Array(CommandLine.arguments.dropFirst())
let components = arguments.first == "--components"
if components {
    arguments.removeFirst()
}
guard arguments.count == 1, let path = arguments.first, !path.hasPrefix("--") else {
    fail("give the path of the PNG to write, after `--components` or alone, and nothing else")
}

let page = HStack(alignment: .top, spacing: 0) {
    ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        Group {
            if components {
                ComponentCatalog(scrolls: false)
            } else {
                TokenCatalog(scrolls: false)
            }
        }
        .frame(width: pageWidth)
        .environment(\.colorScheme, scheme)
    }
}

let renderer = ImageRenderer(content: page)
renderer.scale = 2
guard let image = renderer.cgImage else {
    fail("the catalog drew no image")
}

let url = URL(fileURLWithPath: path)
guard
    let destination = CGImageDestinationCreateWithURL(
        url as CFURL, UTType.png.identifier as CFString, 1, nil)
else {
    fail("cannot write \(path)")
}
CGImageDestinationAddImage(destination, image, nil)
guard CGImageDestinationFinalize(destination) else {
    fail("cannot write \(path)")
}
print("\(path): \(image.width) x \(image.height) pixels")
