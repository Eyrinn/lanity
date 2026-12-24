// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// The surface a component's previews draw it on: the canvas colour, with room around it.
struct PreviewSurface<Content: View>: View {
    private let scrolls: Bool
    private let content: Content

    /// - Parameter scrolls: Whether the surface scrolls. `ImageRenderer` draws nothing inside a
    ///   scroll view, so a surface drawn into an image is made with `false`, at its full height.
    init(scrolls: Bool = true, @ViewBuilder content: () -> Content) {
        self.scrolls = scrolls
        self.content = content()
    }

    var body: some View {
        if scrolls {
            ScrollView { page }
                .background(Tokens.Theme.bgCanvas)
        } else {
            page
                .background(Tokens.Theme.bgCanvas)
        }
    }

    private var page: some View {
        VStack(alignment: .leading, spacing: Tokens.Dimension.space16) {
            content
        }
        .padding(Tokens.Dimension.space20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
