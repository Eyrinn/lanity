// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// Lays out a bar of exactly three subviews: a leading view, a title and a trailing view.
///
/// The leading view sits at the leading edge and the trailing view at the trailing edge. The
/// title is centred on the whole width of the bar, not between the two side views, so it does
/// not move when one of them is wider or hidden. The centred title gets the width left between
/// two equal side insets, each the wider side view plus a gap, and never less than
/// `minimumSideWidth`.
///
/// When the title does not fit that width and the space between the two side views is wider,
/// the title takes that space instead and is centred in it. That space ends a gap away from
/// each side view, and `minimumSideWidth` does not apply to it. This keeps the title readable
/// when a side view is wide, as it is at the largest text sizes. A title longer than the width
/// it gets is cut by the title view itself.
struct CenteredTitleLayout: Layout {
    /// The smallest inset on each side of a centred title.
    var minimumSideWidth: CGFloat = 0
    /// The space between the wider side view and the title.
    var gap: CGFloat = Tokens.Dimension.space8

    /// The inset on each side of the title.
    static func sideInset(leading: CGFloat, trailing: CGFloat, gap: CGFloat, minimum: CGFloat) -> CGFloat {
        max(minimum, max(leading, trailing) + gap)
    }

    /// The width the title gets in a bar of the given width, and the x of its centre from the
    /// bar's leading edge.
    ///
    /// - Parameter title: The width the title would take on one line.
    static func titleSlot(
        width: CGFloat, leading: CGFloat, title: CGFloat, trailing: CGFloat, gap: CGFloat, minimum: CGFloat
    ) -> (width: CGFloat, midX: CGFloat) {
        let inset = sideInset(leading: leading, trailing: trailing, gap: gap, minimum: minimum)
        let centred = max(0, width - 2 * inset)
        let leadingEdge = leading + gap
        let trailingEdge = trailing + gap
        let between = max(0, width - leadingEdge - trailingEdge)
        guard title > centred, between > centred else { return (centred, width / 2) }
        return (between, leadingEdge + between / 2)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 3 else { return .zero }
        let leading = subviews[0].sizeThatFits(.unspecified)
        let trailing = subviews[2].sizeThatFits(.unspecified)
        let idealTitle = subviews[1].sizeThatFits(.unspecified).width
        let width: CGFloat
        if let proposed = proposal.width, proposed.isFinite {
            width = proposed
        } else {
            let inset = Self.sideInset(
                leading: leading.width, trailing: trailing.width, gap: gap, minimum: minimumSideWidth)
            width = 2 * inset + idealTitle
        }
        let slot = Self.titleSlot(
            width: width, leading: leading.width, title: idealTitle, trailing: trailing.width,
            gap: gap, minimum: minimumSideWidth)
        let title = subviews[1].sizeThatFits(ProposedViewSize(width: slot.width, height: nil))
        return CGSize(width: width, height: max(leading.height, title.height, trailing.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let leading = subviews[0].sizeThatFits(.unspecified)
        let trailing = subviews[2].sizeThatFits(.unspecified)
        let slot = Self.titleSlot(
            width: bounds.width, leading: leading.width,
            title: subviews[1].sizeThatFits(.unspecified).width, trailing: trailing.width,
            gap: gap, minimum: minimumSideWidth)
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading, proposal: .unspecified)
        subviews[1].place(
            at: CGPoint(x: bounds.minX + slot.midX, y: bounds.midY),
            anchor: .center,
            proposal: ProposedViewSize(width: slot.width, height: bounds.height)
        )
        subviews[2].place(at: CGPoint(x: bounds.maxX, y: bounds.midY), anchor: .trailing, proposal: .unspecified)
    }
}
