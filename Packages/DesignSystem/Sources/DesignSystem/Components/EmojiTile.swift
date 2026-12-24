// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// An emoji on a tinted square with rounded corners, such as a habit's emoji.
///
/// It is decoration beside a name that says the same, so VoiceOver skips it. The square grows
/// with the text size, so the emoji always fits in it.
public struct EmojiTile: View {
    public enum Size: Sendable {
        /// 44 points at the default text size.
        case medium
        /// 72 points at the default text size.
        case large
    }

    public enum Tone: Sendable {
        /// A tint of the accent colour.
        case accent
        /// The tint for something done.
        case done
        /// The fill of a control, with no colour.
        case neutral
    }

    private let emoji: String
    private let size: Size
    private let tone: Tone

    @ScaledMetric(relativeTo: .title2) private var mediumSide: CGFloat = 44
    @ScaledMetric(relativeTo: .largeTitle) private var largeSide: CGFloat = 72

    public init(_ emoji: String, size: Size = .medium, tone: Tone = .accent) {
        self.emoji = emoji
        self.size = size
        self.tone = tone
    }

    public var body: some View {
        Text(emoji)
            .typography(size == .medium ? Tokens.Typography.iOSTitle2 : Tokens.Typography.iOSLargeTitle)
            .foregroundStyle(Tokens.Theme.textPrimary)
            .frame(width: side, height: side)
            .background(
                fill,
                in: RoundedRectangle(
                    cornerRadius: size == .medium ? Tokens.Dimension.radius14 : Tokens.Dimension.radius24,
                    style: .continuous
                )
            )
            .accessibilityHidden(true)
    }

    private var side: CGFloat {
        size == .medium ? mediumSide : largeSide
    }

    private var fill: Color {
        switch tone {
        case .accent: Tokens.Theme.accentTint
        case .done: Tokens.Theme.statusDoneTint
        case .neutral: Tokens.Theme.controlFill
        }
    }
}

#Preview("Light") {
    EmojiTilePreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    EmojiTilePreview()
        .preferredColorScheme(.dark)
}

private struct EmojiTilePreview: View {
    var body: some View {
        PreviewSurface {
            ForEach([EmojiTile.Size.medium, .large], id: \.self) { size in
                HStack(spacing: Tokens.Dimension.space12) {
                    EmojiTile("🦷", size: size, tone: .accent)
                    EmojiTile("🦷", size: size, tone: .done)
                    EmojiTile("🦷", size: size, tone: .neutral)
                }
            }
        }
    }
}
