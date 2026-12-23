// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// Every design token on one page: the text styles, the theme colours, the spacing and the
/// radii. It exists for its previews, which show the tokens in light and in dark, and for the
/// package's `render-token-catalog` tool, which draws it into an image.
public struct TokenCatalog: View {
    private let scrolls: Bool

    /// - Parameter scrolls: Whether the page scrolls. `ImageRenderer` draws nothing inside a
    ///   scroll view, so a page drawn into an image is made with `false`, at its full height.
    public init(scrolls: Bool = true) {
        self.scrolls = scrolls
    }

    public var body: some View {
        if scrolls {
            ScrollView { page }
                .background(Tokens.Theme.bgCanvas)
        } else {
            page
                .background(Tokens.Theme.bgCanvas)
        }
    }

    private var page: some View {
        VStack(alignment: .leading, spacing: Tokens.Dimension.space24) {
            section("Text styles") {
                ForEach(Tokens.Typography.all, id: \.name) { token in
                    Text(token.name)
                        .typography(token.value)
                        .foregroundStyle(Tokens.Theme.textPrimary)
                }
            }
            section("Theme colours") {
                ForEach(Tokens.Theme.all, id: \.name) { token in
                    HStack(spacing: Tokens.Dimension.space12) {
                        RoundedRectangle(cornerRadius: Tokens.Dimension.radius8)
                            .fill(token.value.color)
                            .overlay {
                                RoundedRectangle(cornerRadius: Tokens.Dimension.radius8)
                                    .strokeBorder(Tokens.Theme.borderSubtle)
                            }
                            .frame(width: Tokens.Dimension.space40, height: Tokens.Dimension.space40)
                        Text(token.name)
                            .typography(Tokens.Typography.iOSBody)
                            .foregroundStyle(Tokens.Theme.textPrimary)
                    }
                }
            }
            section("Spacing and radii") {
                ForEach(Tokens.Dimension.all, id: \.name) { token in
                    Text("\(token.name): \(Int(token.value)) pt")
                        .typography(Tokens.Typography.iOSBody)
                        .foregroundStyle(Tokens.Theme.textSecondary)
                }
            }
        }
        .padding(Tokens.Dimension.space20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func section(
        _ title: String, @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Dimension.space8) {
            Text(title)
                .typography(Tokens.Typography.displayCard)
                .foregroundStyle(Tokens.Theme.textPrimary)
            content()
        }
    }
}

#Preview("Light") {
    TokenCatalog()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    TokenCatalog()
        .preferredColorScheme(.dark)
}
