// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import Testing

@Test func atTheUpperBoundPlusIsDisabledAndMinusIsNot() {
    let bounds = StepperBounds(0...7)
    #expect(bounds.canIncrement(7) == false)
    #expect(bounds.canDecrement(7))
}

@Test func atTheLowerBoundMinusIsDisabledAndPlusIsNot() {
    let bounds = StepperBounds(0...7)
    #expect(bounds.canDecrement(0) == false)
    #expect(bounds.canIncrement(0))
}

@Test func betweenTheBoundsBothButtonsAreEnabled() {
    let bounds = StepperBounds(0...7)
    #expect(bounds.canDecrement(3))
    #expect(bounds.canIncrement(3))
}

@Test func aPressAtABoundLeavesTheValueWhereItIs() {
    let bounds = StepperBounds(0...7)
    #expect(bounds.incremented(7) == 7)
    #expect(bounds.decremented(0) == 0)
}

@Test func aPressMovesTheValueOneStep() {
    let bounds = StepperBounds(0...10, step: 2)
    #expect(bounds.incremented(4) == 6)
    #expect(bounds.decremented(4) == 2)
}

@Test func aStepThatWouldPassABoundStopsAtIt() {
    let bounds = StepperBounds(0...10, step: 3)
    #expect(bounds.incremented(9) == 10)
    #expect(bounds.decremented(1) == 0)
}

@Test func aValueOutsideTheRangeIsBroughtBackIntoIt() {
    let bounds = StepperBounds(1...5)
    #expect(bounds.clamped(9) == 5)
    #expect(bounds.clamped(-2) == 1)
    #expect(bounds.incremented(9) == 5)
    #expect(bounds.decremented(-2) == 1)
}

@Test func aStepBelowOneIsTakenAsOne() {
    let bounds = StepperBounds(0...5, step: 0)
    #expect(bounds.step == 1)
    #expect(bounds.incremented(2) == 3)
}
