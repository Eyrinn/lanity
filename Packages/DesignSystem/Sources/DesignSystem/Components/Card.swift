// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// A raised surface with rounded corners that groups content, such as the rows of a list.
///
/// The card adds no padding: the content sets its own, because rows of a list sit edge to
/// edge and other content needs room around it.
public struct Card<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        content
            .background(
                Tokens.Theme.bgElevated,
                in: RoundedRectangle(cornerRadius: Tokens.Dimension.radius20, style: .continuous)
            )
    }
}

#Preview("Light") {
    CardPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    CardPreview()
        .preferredColorScheme(.dark)
}

private struct CardPreview: View {
    var body: some View {
        PreviewSurface {
            Card {
                Text("Content of a card")
                    .typography(Tokens.Typography.iOSBody)
                    .foregroundStyle(Tokens.Theme.textPrimary)
                    .padding(Tokens.Dimension.space16)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
