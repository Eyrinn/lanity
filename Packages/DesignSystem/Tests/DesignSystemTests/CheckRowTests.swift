// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

@testable import DesignSystem
import CoreGraphics
import SwiftUI
import Testing

/// The colours of a view drawn in the light scheme, as `0xRRGGBB`, for each pixel the view
/// covers whole.
///
/// A pixel covered whole has the highest alpha in the image. That alpha is below 255 where the
/// platform draws the view translucent, as macOS does for a disabled plain button, so each
/// colour is read back without the alpha it was drawn with.
@MainActor func coveredPixels<Content: View>(of content: Content, width: CGFloat) throws -> [UInt32] {
    let renderer = ImageRenderer(
        content: content
            .frame(width: width)
            .environment(\.colorScheme, .light)
    )
    renderer.scale = 2
    let image = try #require(renderer.cgImage)
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
    let drawn: Bool = bytes.withUnsafeMutableBytes { buffer in
        guard let context = CGContext(
            data: buffer.baseAddress, width: image.width, height: image.height,
            bitsPerComponent: 8, bytesPerRow: image.width * 4, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return false }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return true
    }
    #expect(drawn)
    let full = stride(from: 3, to: bytes.count, by: 4).map { bytes[$0] }.max() ?? 0
    guard full > 0 else { return [] }
    func straight(_ byte: UInt8) -> UInt32 {
        UInt32(min(255, (Int(byte) * 255 + Int(full) / 2) / Int(full)))
    }
    return stride(from: 0, to: bytes.count, by: 4).compactMap { index in
        guard bytes[index + 3] == full else { return nil }
        return straight(bytes[index]) << 16 | straight(bytes[index + 1]) << 8 | straight(bytes[index + 2])
    }
}

/// Whether two `0xRRGGBB` colours differ by at most `tolerance` in each channel.
func isNear(_ pixel: UInt32, _ color: UInt32, tolerance: Int = 6) -> Bool {
    [16, 8, 0].allSatisfy { shift in
        abs(Int((pixel >> shift) & 0xFF) - Int((color >> shift) & 0xFF)) <= tolerance
    }
}

/// A disabled row is drawn in the disabled colours, its checkmark too.
@MainActor @Test func aDisabledChosenRowDrawsItsCheckmarkInTheDisabledColour() throws {
    let row = CheckRow("English", isSelected: true) {}
        .disabled(true)
    let pixels = try coveredPixels(of: row, width: 320)
    let accent = Tokens.Theme.Values.iconAccent.value(for: .light) >> 8
    let disabled = Tokens.Theme.Values.disabledText.value(for: .light) >> 8
    #expect(!pixels.contains { isNear($0, accent) })
    #expect(pixels.contains { isNear($0, disabled) })
}
