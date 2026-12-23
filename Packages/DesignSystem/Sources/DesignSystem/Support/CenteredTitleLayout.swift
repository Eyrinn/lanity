// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// Lays out a bar of exactly three subviews: a leading view, a title and a trailing view.
///
/// The leading view sits at the leading edge and the trailing view at the trailing edge. The
/// title is centred on the whole width of the bar, not between the two side views, so it does
/// not move when one of them is wider or hidden. The title gets the width left between two
/// equal side insets, each the wider side view plus a gap, and never less than
/// `minimumSideWidth`. A title longer than that width is cut by the title view itself.
struct CenteredTitleLayout: Layout {
    /// The smallest inset on each side of the title.
    var minimumSideWidth: CGFloat = 0
    /// The space between the wider side view and the title.
    var gap: CGFloat = Tokens.Dimension.space8

    /// The inset on each side of the title.
    static func sideInset(leading: CGFloat, trailing: CGFloat, gap: CGFloat, minimum: CGFloat) -> CGFloat {
        max(minimum, max(leading, trailing) + gap)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 3 else { return .zero }
        let leading = subviews[0].sizeThatFits(.unspecified)
        let trailing = subviews[2].sizeThatFits(.unspecified)
        let inset = Self.sideInset(
            leading: leading.width, trailing: trailing.width, gap: gap, minimum: minimumSideWidth)
        let width: CGFloat
        if let proposed = proposal.width, proposed.isFinite {
            width = proposed
        } else {
            width = 2 * inset + subviews[1].sizeThatFits(.unspecified).width
        }
        let title = subviews[1].sizeThatFits(ProposedViewSize(width: max(0, width - 2 * inset), height: nil))
        return CGSize(width: width, height: max(leading.height, title.height, trailing.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let leading = subviews[0].sizeThatFits(.unspecified)
        let trailing = subviews[2].sizeThatFits(.unspecified)
        let inset = Self.sideInset(
            leading: leading.width, trailing: trailing.width, gap: gap, minimum: minimumSideWidth)
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading, proposal: .unspecified)
        subviews[1].place(
            at: CGPoint(x: bounds.midX, y: bounds.midY),
            anchor: .center,
            proposal: ProposedViewSize(width: max(0, bounds.width - 2 * inset), height: bounds.height)
        )
        subviews[2].place(at: CGPoint(x: bounds.maxX, y: bounds.midY), anchor: .trailing, proposal: .unspecified)
    }
}
