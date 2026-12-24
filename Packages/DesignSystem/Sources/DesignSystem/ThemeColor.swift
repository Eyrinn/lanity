// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// One colour of the theme: a light value and a dark value, each an sRGB colour with alpha.
///
/// `color` follows the appearance. It reads the appearance each time the colour is drawn,
/// so a switch between light and dark changes it without a restart, and
/// `preferredColorScheme` changes it too.
public struct ThemeColor: Sendable, Hashable {
    /// The light value, as `0xRRGGBBAA`.
    public let light: UInt32
    /// The dark value, as `0xRRGGBBAA`.
    public let dark: UInt32

    public init(light: UInt32, dark: UInt32) {
        self.light = light
        self.dark = dark
    }

    /// The value for one colour scheme, as `0xRRGGBBAA`.
    public func value(for scheme: ColorScheme) -> UInt32 {
        scheme == .dark ? dark : light
    }

    /// The colour, resolved for the current appearance each time it is drawn.
    public var color: Color {
        let light = light
        let dark = dark
        #if canImport(UIKit)
        return Color(uiColor: UIColor { traits in
            UIColor(rgba: traits.userInterfaceStyle == .dark ? dark : light)
        })
        #elseif canImport(AppKit)
        return Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(rgba: isDark ? dark : light)
        })
        #endif
    }
}

/// The red, green, blue and alpha components of `0xRRGGBBAA`, from 0 to 1.
func components(of rgba: UInt32) -> (red: Double, green: Double, blue: Double, alpha: Double) {
    (
        red: Double((rgba >> 24) & 0xFF) / 255,
        green: Double((rgba >> 16) & 0xFF) / 255,
        blue: Double((rgba >> 8) & 0xFF) / 255,
        alpha: Double(rgba & 0xFF) / 255
    )
}

#if canImport(UIKit)
extension UIColor {
    convenience init(rgba: UInt32) {
        let c = components(of: rgba)
        self.init(red: c.red, green: c.green, blue: c.blue, alpha: c.alpha)
    }
}
#elseif canImport(AppKit)
extension NSColor {
    convenience init(rgba: UInt32) {
        let c = components(of: rgba)
        self.init(srgbRed: c.red, green: c.green, blue: c.blue, alpha: c.alpha)
    }
}
#endif
