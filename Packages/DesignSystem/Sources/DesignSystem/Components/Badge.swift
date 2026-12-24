// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// A small pill that marks a status, with a short label and an optional glyph before it.
///
/// It is not interactive. VoiceOver reads it as one element: the glyph's label, then the
/// badge's label. A glyph always comes with a label of its own, because the same glyph can
/// mean different things on different badges.
public struct Badge: View {
    public enum Tone: Sendable {
        /// A neutral fill and secondary text.
        case neutral
        /// A tint of the accent colour and accent text.
        case accent
        /// The done status's tint and accent text, for something that is done.
        case done
    }

    private let label: LocalizedStringKey
    private let icon: Glyph?
    private let iconLabel: LocalizedStringKey?
    private let tone: Tone

    /// A badge with a label only.
    public init(_ label: LocalizedStringKey, tone: Tone = .neutral) {
        self.label = label
        self.icon = nil
        self.iconLabel = nil
        self.tone = tone
    }

    /// A badge with a glyph before its label.
    ///
    /// - Parameters:
    ///   - label: The text the badge shows.
    ///   - icon: The glyph before the text.
    ///   - iconLabel: What the glyph means on this badge. VoiceOver reads it before the text.
    ///   - tone: The badge's colours.
    public init(
        _ label: LocalizedStringKey,
        icon: Glyph,
        iconLabel: LocalizedStringKey,
        tone: Tone = .neutral
    ) {
        self.label = label
        self.icon = icon
        self.iconLabel = iconLabel
        self.tone = tone
    }

    public var body: some View {
        HStack(spacing: Tokens.Dimension.space4) {
            if let icon, let iconLabel {
                GlyphView(icon, side: 12)
                    .foregroundStyle(tone == .neutral ? Tokens.Theme.iconSecondary : Tokens.Theme.iconAccent)
                    .accessibilityLabel(Text(iconLabel))
            }
            Text(label)
                .typography(Tokens.Typography.iOSFootnoteEmphasized)
                .lineLimit(1)
                .foregroundStyle(tone == .neutral ? Tokens.Theme.textSecondary : Tokens.Theme.textAccent)
        }
        .padding(.horizontal, Tokens.Dimension.space8)
        .frame(minHeight: 24)
        .background(fill, in: Capsule())
        .accessibilityElement(children: .combine)
    }

    private var fill: Color {
        switch tone {
        case .neutral: Tokens.Theme.controlFill
        case .accent: Tokens.Theme.accentTint
        case .done: Tokens.Theme.statusDoneTint
        }
    }
}

#Preview("Light") {
    BadgePreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    BadgePreview()
        .preferredColorScheme(.dark)
}

private struct BadgePreview: View {
    var body: some View {
        PreviewSurface {
            HStack(spacing: Tokens.Dimension.space8) {
                Badge("Backfilled", icon: .arrowUturnBackward, iconLabel: "Past day", tone: .neutral)
                Badge("Backfilled", icon: .arrowUturnBackward, iconLabel: "Past day", tone: .accent)
                Badge("Backfilled", icon: .arrowUturnBackward, iconLabel: "Past day", tone: .done)
                Badge("Backfilled", tone: .accent)
            }
        }
    }
}
