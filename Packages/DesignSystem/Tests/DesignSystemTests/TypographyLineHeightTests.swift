// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

@testable import DesignSystem
import SwiftUI
import Testing

@Test func everyTextStyleCarriesALineHeightOfTheDesign() {
    for token in Tokens.Typography.all {
        #expect(token.value.lineHeight >= 1, "\(token.name)")
    }
}

@Test func theDisplayTitleLinesAre34PointsApartAtTheDefaultSize() {
    let token = Tokens.Typography.displayTitle
    // A 28-point font whose own lines are 33 points apart needs 1 more point between them.
    let extra = TypographyToken.extraLineSpacing(pointSize: 28, fontLineHeight: 33, lineHeight: token.lineHeight)
    #expect(abs(33 + extra - 34) < 0.01)
}

@Test func theLineSpacingGrowsWithTheTextSize() {
    let token = Tokens.Typography.iOSSubheadline
    let atDefault = TypographyToken.extraLineSpacing(pointSize: 15, fontLineHeight: 18, lineHeight: token.lineHeight)
    let atLargest = TypographyToken.extraLineSpacing(pointSize: 30, fontLineHeight: 36, lineHeight: token.lineHeight)
    #expect(atLargest > atDefault)
}

@Test func aFontWhoseOwnLinesAreFartherApartKeepsItsSpacing() {
    #expect(TypographyToken.extraLineSpacing(pointSize: 15, fontLineHeight: 22, lineHeight: 1.3333) == 0)
}

@MainActor @Test func aStyleWithNoLetterSpacingDrawsTheTextAsWideAsItsFontAlone() {
    let text = "Lanity grows one piece at a time."
    for token in Tokens.Typography.all where token.value.tracking == 0 {
        let styled = ImageRenderer(content: Text(text).typography(token.value).fixedSize()).cgImage?.width
        let plain = ImageRenderer(content: Text(text).font(token.value.font).fixedSize()).cgImage?.width
        #expect(styled != nil && styled == plain, "\(token.name)")
    }
}
