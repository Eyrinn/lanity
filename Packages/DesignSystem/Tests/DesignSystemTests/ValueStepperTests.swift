// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

@testable import DesignSystem
import CoreGraphics
import SwiftUI
import Testing

/// A value stepper with a value between its bounds, so that only `isEnabled` can disable it.
@MainActor private func stepper(isEnabled: Bool, scheme: ColorScheme = .light) -> some View {
    ValueStepper("Daily goal", value: .constant(3), in: 0...7)
        .disabled(!isEnabled)
        .environment(\.colorScheme, scheme)
}

/// The alpha of every pixel of a view drawn at twice its size.
@MainActor private func alphas<Content: View>(of content: Content) throws -> [UInt8] {
    let renderer = ImageRenderer(content: content)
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
    return stride(from: 3, to: bytes.count, by: 4).map { bytes[$0] }
}

/// The number of pixels whose alpha is within 2 of `alpha`.
private func count(_ pixels: [UInt8], near alpha: UInt32) -> Int {
    pixels.filter { abs(Int($0) - Int(alpha)) <= 2 }.count
}

/// A stepper disabled as a whole draws its value in the disabled text colour, and neither
/// button keeps its disc.
@MainActor @Test func aDisabledStepperDrawsItsValueInTheDisabledColourAndNoDisc() throws {
    let pixels = try coveredPixels(of: stepper(isEnabled: false), width: 200)
    let primary = Tokens.Theme.Values.textPrimary.value(for: .light) >> 8
    let disabled = Tokens.Theme.Values.disabledText.value(for: .light) >> 8
    let disc = Tokens.Theme.Values.controlSelected.value(for: .light) >> 8
    #expect(!pixels.contains { isNear($0, primary) })
    #expect(pixels.contains { isNear($0, disabled) })
    #expect(!pixels.contains { isNear($0, disc) })
}

/// A stepper disabled as a whole draws its track in the disabled fill, not the control fill.
///
/// The dark scheme is used because the two fills differ there only in their alpha, and the
/// track covers more pixels than anything drawn on it.
@MainActor @Test func aDisabledStepperDrawsItsTrackInTheDisabledFill() throws {
    let pixels = try alphas(of: stepper(isEnabled: false, scheme: .dark))
    let control = Tokens.Theme.Values.controlFill.value(for: .dark) & 0xFF
    let disabled = Tokens.Theme.Values.disabledFill.value(for: .dark) & 0xFF
    #expect(count(pixels, near: disabled) > count(pixels, near: control))
}

/// An enabled stepper keeps the control fill on its track, so the test above tells them apart.
@MainActor @Test func anEnabledStepperDrawsItsTrackInTheControlFill() throws {
    let pixels = try alphas(of: stepper(isEnabled: true, scheme: .dark))
    let control = Tokens.Theme.Values.controlFill.value(for: .dark) & 0xFF
    let disabled = Tokens.Theme.Values.disabledFill.value(for: .dark) & 0xFF
    #expect(count(pixels, near: control) > count(pixels, near: disabled))
}
