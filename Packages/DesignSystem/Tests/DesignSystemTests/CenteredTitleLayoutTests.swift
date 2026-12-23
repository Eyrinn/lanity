// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

@testable import DesignSystem
import SwiftUI
import Testing

@Test func theTitleInsetFollowsTheWiderSideViewPlusTheGap() {
    #expect(CenteredTitleLayout.sideInset(leading: 52, trailing: 36, gap: 8, minimum: 0) == 60)
    #expect(CenteredTitleLayout.sideInset(leading: 30, trailing: 72, gap: 8, minimum: 0) == 80)
}

@Test func aMissingSideViewDoesNotMoveTheTitle() {
    let both = CenteredTitleLayout.sideInset(leading: 52, trailing: 36, gap: 8, minimum: 0)
    let withoutTrailing = CenteredTitleLayout.sideInset(leading: 52, trailing: 0, gap: 8, minimum: 0)
    #expect(both == withoutTrailing)
}

@Test func theTitleInsetIsNeverBelowTheMinimum() {
    #expect(CenteredTitleLayout.sideInset(leading: 44, trailing: 30, gap: 8, minimum: 72) == 72)
}

/// The widths a view was placed at, in the order the layout placed it.
private final class PlacedWidths: @unchecked Sendable {
    var widths: [CGFloat] = []
}

/// Takes every width it is offered and records the width it is placed at.
private struct RecordsPlacedWidth: Layout {
    let record: PlacedWidths

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: proposal.width ?? 200, height: 20)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        record.widths.append(bounds.width)
    }
}

/// At the largest text sizes a side action can be wider than a third of the bar. The title then
/// gets the space between the two side views, not a centred width that is almost nothing.
@MainActor @Test func aWideSideViewLeavesTheTitleTheSpaceBetweenTheSideViews() throws {
    let record = PlacedWidths()
    let bar = CenteredTitleLayout {
        Color.clear.frame(width: 170, height: 44)
        RecordsPlacedWidth(record: record) { Color.clear }
        Color.clear.frame(width: 80, height: 44)
    }
    .frame(width: 353, height: 44)
    _ = ImageRenderer(content: bar).cgImage
    let placed = try #require(record.widths.last)
    // 353 points, less the leading view and its gap (178) and the trailing view and its gap (88).
    #expect(placed == 87)
}

@Test func aTitleThatFitsStaysCentredOnTheWholeBar() {
    let slot = CenteredTitleLayout.titleSlot(
        width: 353, leading: 60, title: 100, trailing: 40, gap: 8, minimum: 0)
    #expect(slot.width == 217)
    #expect(slot.midX == 176.5)
}
