// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// A small pill that marks a status, with a short label and an optional glyph before it.
///
/// It is not interactive. VoiceOver reads its label.
public struct Badge: View {
    public enum Tone: Sendable {
        /// A neutral fill and secondary text.
        case neutral
        /// A tint of the accent colour and accent text.
        case accent
    }

    private let label: LocalizedStringKey
    private let icon: Glyph?
    private let tone: Tone

    public init(_ label: LocalizedStringKey, icon: Glyph? = nil, tone: Tone = .neutral) {
        self.label = label
        self.icon = icon
        self.tone = tone
    }

    public var body: some View {
        HStack(spacing: Tokens.Dimension.space4) {
            if let icon {
                GlyphView(icon, side: 12)
                    .foregroundStyle(tone == .accent ? Tokens.Theme.iconAccent : Tokens.Theme.iconSecondary)
            }
            Text(label)
                .typography(Tokens.Typography.iOSFootnoteEmphasized)
                .lineLimit(1)
                .foregroundStyle(tone == .accent ? Tokens.Theme.textAccent : Tokens.Theme.textSecondary)
        }
        .padding(.horizontal, Tokens.Dimension.space8)
        .frame(minHeight: 24)
        .background(tone == .accent ? Tokens.Theme.accentTint : Tokens.Theme.controlFill, in: Capsule())
        .accessibilityElement(children: .combine)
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
                Badge("Backfilled", icon: .arrowUturnBackward, tone: .neutral)
                Badge("Backfilled", icon: .arrowUturnBackward, tone: .accent)
                Badge("Backfilled", tone: .accent)
            }
        }
    }
}
