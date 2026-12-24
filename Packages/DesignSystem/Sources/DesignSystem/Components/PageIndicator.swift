// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// The dots that show which page of a pager is on the screen: one dot per page, and the dot of
/// the current page drawn as a longer capsule. A tap on a dot shows its page.
///
/// The dots sit on a capsule of the chrome material. Each dot takes the touches in its own
/// part of the capsule, over a height of 44 points, so a small dot is still easy to hit.
///
/// VoiceOver reads the indicator as one adjustable element. Its label is "Pages", and its
/// value is the text the caller gives for the current page, such as "Day, page 2 of 3". A
/// swipe up shows the next page, and a swipe down shows the previous page.
public struct PageIndicator: View {
    @Binding private var selection: Int
    private let count: Int
    private let pageDescription: (Int) -> Text

    /// - Parameters:
    ///   - selection: The index of the current page, from 0 to `count - 1`.
    ///   - count: The number of pages. It is at least 1.
    ///   - pageDescription: What VoiceOver reads for the page at an index, such as its name
    ///     and its position.
    public init(selection: Binding<Int>, count: Int, pageDescription: @escaping (Int) -> Text) {
        self._selection = selection
        self.count = max(count, 1)
        self.pageDescription = pageDescription
    }

    private var steps: PageSteps { PageSteps(count: count) }

    public var body: some View {
        let current = steps.clamped(selection)
        HStack(spacing: Tokens.Dimension.space4) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == current ? Tokens.Theme.iconPrimary : Tokens.Theme.iconSecondary)
                    .frame(width: index == current ? 18 : 6, height: 6)
            }
        }
        .padding(.vertical, Tokens.Dimension.space8)
        .padding(.horizontal, Tokens.Dimension.space12)
        .background(Tokens.Theme.materialChrome, in: Capsule())
        .overlay {
            Capsule().strokeBorder(Tokens.Theme.materialChromeStroke, lineWidth: 1)
        }
        .overlay { tapAreas }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Pages"))
        .accessibilityValue(pageDescription(current))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: select(steps.next(current))
            case .decrement: select(steps.previous(current))
            @unknown default: break
            }
        }
    }

    /// One area per dot, side by side over the whole capsule, each 44 points high.
    private var tapAreas: some View {
        HStack(spacing: 0) {
            ForEach(0..<count, id: \.self) { index in
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture { select(index) }
            }
        }
        .padding(.vertical, -(TouchTarget.minimum - 24) / 2)
    }

    private func select(_ index: Int) {
        let index = steps.clamped(index)
        guard index != selection else { return }
        withAnimation {
            selection = index
        }
    }
}

/// The pages a page indicator can move to: it never moves before the first page or past the
/// last one.
struct PageSteps: Hashable, Sendable {
    let count: Int

    init(count: Int) {
        self.count = max(count, 1)
    }

    /// The index brought into the range of pages.
    func clamped(_ index: Int) -> Int {
        min(max(index, 0), count - 1)
    }

    /// The page after `index`, or the last page when `index` is the last one.
    func next(_ index: Int) -> Int {
        clamped(clamped(index) + 1)
    }

    /// The page before `index`, or the first page when `index` is the first one.
    func previous(_ index: Int) -> Int {
        clamped(clamped(index) - 1)
    }
}

#Preview("Light") {
    PageIndicatorPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    PageIndicatorPreview()
        .preferredColorScheme(.dark)
}

private struct PageIndicatorPreview: View {
    @State private var selection = 1

    var body: some View {
        PreviewSurface {
            ForEach(0..<3, id: \.self) { index in
                PageIndicator(selection: .constant(index), count: 3) { Text("Page \($0 + 1)") }
            }
            PageIndicator(selection: $selection, count: 3) { Text("Page \($0 + 1)") }
        }
    }
}
