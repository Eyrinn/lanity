// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// The surface a component's previews draw it on: the canvas colour, with room around it.
struct PreviewSurface<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tokens.Dimension.space16) {
                content
            }
            .padding(Tokens.Dimension.space20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Tokens.Theme.bgCanvas)
    }
}
