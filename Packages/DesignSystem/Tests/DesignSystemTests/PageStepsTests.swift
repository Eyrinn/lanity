// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

@testable import DesignSystem
import SwiftUI
import Testing

@Test func theNextPageIsOneAfterTheCurrentPage() {
    let steps = PageSteps(count: 3)
    #expect(steps.next(0) == 1)
    #expect(steps.next(1) == 2)
}

@Test func thePreviousPageIsOneBeforeTheCurrentPage() {
    let steps = PageSteps(count: 3)
    #expect(steps.previous(2) == 1)
    #expect(steps.previous(1) == 0)
}

@Test func theIndicatorDoesNotMovePastTheFirstOrTheLastPage() {
    let steps = PageSteps(count: 3)
    #expect(steps.next(2) == 2)
    #expect(steps.previous(0) == 0)
}

@Test func anIndexOutsideThePagesIsBroughtBackIntoThem() {
    let steps = PageSteps(count: 3)
    #expect(steps.clamped(7) == 2)
    #expect(steps.clamped(-1) == 0)
    #expect(steps.next(-4) == 1)
}

@Test func aPagerWithNoPagesIsTreatedAsOnePage() {
    let steps = PageSteps(count: 0)
    #expect(steps.count == 1)
    #expect(steps.next(0) == 0)
}

@MainActor
@Test func theToolbarAndTheIndicatorBuildForEveryPage() {
    for index in 0..<3 {
        _ = Toolbar(selection: .constant(index), count: 3, pageDescription: { Text("\($0)") }) {}.body
        _ = PageIndicator(selection: .constant(index), count: 3) { Text("\($0)") }.body
    }
}
