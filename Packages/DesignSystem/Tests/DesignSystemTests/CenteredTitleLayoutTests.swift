// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

@testable import DesignSystem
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
