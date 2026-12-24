// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// The bar at the top of a page: a back or a close button, a title, and an optional confirm
/// action at the end, which can be disabled.
///
/// The bar is at least 44 points high. The title stays centred on the page, with at least
/// 72 points on each side. When it does not fit there, as at the largest text sizes, it takes
/// the space between the side views instead. It is one line that ends with an ellipsis when it
/// is too long. VoiceOver reads the title as a heading.
public struct NavigationBar: View {
    /// The button at the leading end of the bar.
    public enum Leading {
        /// A back button, which VoiceOver reads as "Back".
        case back(action: () -> Void)
        /// A close button, which VoiceOver reads as "Close".
        case close(action: () -> Void)
    }

    private let title: LocalizedStringKey
    private let leading: Leading?
    private let confirm: HeaderAction?

    public init(_ title: LocalizedStringKey, leading: Leading? = nil, confirm: HeaderAction? = nil) {
        self.title = title
        self.leading = leading
        self.confirm = confirm
    }

    public var body: some View {
        CenteredTitleLayout(minimumSideWidth: 72) {
            leadingButton
            BarTitle(title)
            HeaderActionButton(action: confirm, typography: Tokens.Typography.iOSHeadline)
        }
        .frame(maxWidth: .infinity, minHeight: TouchTarget.minimum)
    }

    @ViewBuilder private var leadingButton: some View {
        switch leading {
        case .back(let action):
            IconButton(.chevronLeft, label: "Back", style: .glass, shape: .circle, action: action)
        case .close(let action):
            IconButton(.xmark, label: "Close", style: .glass, shape: .circle, action: action)
        case nil:
            Color.clear.frame(width: 0, height: 0)
        }
    }
}

#Preview("Light") {
    NavigationBarPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    NavigationBarPreview()
        .preferredColorScheme(.dark)
}

private struct NavigationBarPreview: View {
    var body: some View {
        PreviewSurface {
            NavigationBar("Habits", leading: .back {}, confirm: HeaderAction("Edit") {})
            NavigationBar("Habits", leading: .back {}, confirm: HeaderAction("Edit", isEnabled: false) {})
            NavigationBar("Habit history", leading: .close {})
        }
    }
}
