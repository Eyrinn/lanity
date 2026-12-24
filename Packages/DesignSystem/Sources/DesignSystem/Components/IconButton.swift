// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// A 44-point button that shows one glyph and no text.
///
/// It has no visible label, so it takes the label VoiceOver reads, such as "Settings". A
/// disabled icon button is drawn in the disabled colours.
public struct IconButton: View {
    public enum Style: Sendable {
        /// A translucent chrome surface, for buttons over the canvas.
        case glass
        /// The accent colour as the fill, for the main action.
        case accent
        /// No fill, an accent glyph: for buttons inside lists and dialogs.
        case plain
    }

    public enum Shape: Sendable {
        /// A square with rounded corners.
        case roundedSquare
        /// A circle.
        case circle
    }

    private let glyph: Glyph
    private let label: LocalizedStringKey
    private let style: Style
    private let shape: Shape
    private let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    public init(
        _ glyph: Glyph,
        label: LocalizedStringKey,
        style: Style = .plain,
        shape: Shape = .roundedSquare,
        action: @escaping () -> Void
    ) {
        self.glyph = glyph
        self.label = label
        self.style = style
        self.shape = shape
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            GlyphView(glyph, side: 20)
                .foregroundStyle(glyphColor)
                .frame(width: TouchTarget.minimum, height: TouchTarget.minimum)
                .background(fill, in: outline)
                .overlay {
                    if let stroke {
                        outline.strokeBorder(stroke, lineWidth: 1)
                    }
                }
                .contentShape(outline)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    /// A rounded square, or a circle: a rounded rectangle whose radius is at least half its
    /// side is drawn as a circle.
    private var outline: RoundedRectangle {
        switch shape {
        case .roundedSquare:
            RoundedRectangle(cornerRadius: Tokens.Dimension.radius16, style: .continuous)
        case .circle:
            RoundedRectangle(cornerRadius: Tokens.Dimension.radiusFull, style: .circular)
        }
    }

    private var fill: Color {
        switch (style, isEnabled) {
        case (.plain, _): .clear
        case (_, false): Tokens.Theme.disabledFill
        case (.glass, true): Tokens.Theme.materialChrome
        case (.accent, true): Tokens.Theme.accentFill
        }
    }

    private var stroke: Color? {
        switch (style, isEnabled) {
        case (.glass, true): Tokens.Theme.materialChromeStroke
        case (.accent, true): Tokens.Theme.accentStroke
        default: nil
        }
    }

    private var glyphColor: Color {
        guard isEnabled else { return Tokens.Theme.disabledText }
        switch style {
        case .glass: return Tokens.Theme.iconPrimary
        case .accent: return Tokens.Theme.iconOnAccent
        case .plain: return Tokens.Theme.iconAccent
        }
    }
}

#Preview("Light") {
    IconButtonPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    IconButtonPreview()
        .preferredColorScheme(.dark)
}

private struct IconButtonPreview: View {
    var body: some View {
        PreviewSurface {
            ForEach([IconButton.Style.glass, .accent, .plain], id: \.self) { style in
                HStack(spacing: Tokens.Dimension.space16) {
                    IconButton(.gear, label: "Settings", style: style) {}
                    IconButton(.gear, label: "Settings", style: style) {}
                        .disabled(true)
                    IconButton(.chevronLeft, label: "Back", style: style, shape: .circle) {}
                }
            }
        }
    }
}
