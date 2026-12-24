// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// The page to the left of Day: a picture of tiles, a title and a note that more sections will
/// come. It has no action.
///
/// The title and the note are centred on the page. When they do not fit, as at the largest
/// text sizes, the page scrolls.
struct MoreToComePage: View {
    var body: some View {
        ViewThatFits(in: .vertical) {
            header
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            ScrollView(.vertical) {
                header
            }
            .scrollIndicators(.hidden)
        }
    }

    private var header: some View {
        VStack(spacing: Tokens.Dimension.space16) {
            TileIllustration()
            Text("More to come")
                .typography(Tokens.Typography.displayTitle)
                .foregroundStyle(Tokens.Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("Lanity grows one piece at a time. This space is kept for what comes next.")
                .typography(Tokens.Typography.iOSSubheadline)
                .foregroundStyle(Tokens.Theme.textSecondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }
}

/// Nine tiles in a 3 by 3 grid: one filled with the accent, two tinted, and six empty with a
/// dashed outline, for the sections still to come. It is decoration, so VoiceOver skips it.
private struct TileIllustration: View {
    private enum Tile {
        case filled
        case tinted
        case empty
    }

    private static let rows: [[Tile]] = [
        [.filled, .tinted, .empty],
        [.tinted, .empty, .empty],
        [.empty, .empty, .empty],
    ]

    private static let side: CGFloat = 48

    var body: some View {
        Grid(horizontalSpacing: Tokens.Dimension.space12, verticalSpacing: Tokens.Dimension.space12) {
            ForEach(Self.rows.indices, id: \.self) { row in
                GridRow {
                    ForEach(Self.rows[row].indices, id: \.self) { column in
                        tile(Self.rows[row][column])
                            .frame(width: Self.side, height: Self.side)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private func tile(_ tile: Tile) -> some View {
        let shape = RoundedRectangle(cornerRadius: Tokens.Dimension.radius8, style: .continuous)
        switch tile {
        case .filled:
            shape
                .fill(Tokens.Theme.accentFill)
                .overlay { shape.strokeBorder(Tokens.Theme.accentStroke, lineWidth: 1) }
        case .tinted:
            shape.fill(Tokens.Theme.accentTint)
        case .empty:
            shape.strokeBorder(Tokens.Theme.borderStrong,
                               style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
        }
    }
}

#Preview("Light") {
    MoreToComePage()
        .padding(Tokens.Dimension.space24)
        .background(Tokens.Theme.bgCanvas)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    MoreToComePage()
        .padding(Tokens.Dimension.space24)
        .background(Tokens.Theme.bgCanvas)
        .preferredColorScheme(.dark)
}
