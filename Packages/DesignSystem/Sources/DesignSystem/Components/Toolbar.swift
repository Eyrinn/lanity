// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// The bar at the top of the pages the user swipes between: the page dots in the centre and a
/// round settings button at the trailing end.
///
/// The bar is 44 points high at every text size, because nothing in it is text. An empty space
/// as wide as the settings button sits at the leading end, so the dots stay centred on the bar.
/// VoiceOver reads the settings button as "Settings".
public struct Toolbar: View {
    @Binding private var selection: Int
    private let count: Int
    private let pageDescription: (Int) -> Text
    private let onSettings: () -> Void

    /// - Parameters:
    ///   - selection: The index of the current page, from 0 to `count - 1`.
    ///   - count: The number of pages.
    ///   - pageDescription: What VoiceOver reads for the page at an index, such as its name
    ///     and its position.
    ///   - onSettings: What a tap on the settings button does.
    public init(
        selection: Binding<Int>,
        count: Int,
        pageDescription: @escaping (Int) -> Text,
        onSettings: @escaping () -> Void
    ) {
        self._selection = selection
        self.count = count
        self.pageDescription = pageDescription
        self.onSettings = onSettings
    }

    public var body: some View {
        HStack(spacing: 0) {
            Color.clear
                .frame(width: TouchTarget.minimum, height: TouchTarget.minimum)
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            PageIndicator(selection: $selection, count: count, pageDescription: pageDescription)
            Spacer(minLength: 0)
            IconButton(.gear, label: "Settings", style: .glass, shape: .circle, action: onSettings)
        }
        .frame(maxWidth: .infinity, minHeight: TouchTarget.minimum, maxHeight: TouchTarget.minimum)
    }
}

#Preview("Light") {
    ToolbarPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ToolbarPreview()
        .preferredColorScheme(.dark)
}

private struct ToolbarPreview: View {
    var body: some View {
        PreviewSurface {
            ForEach(0..<3, id: \.self) { index in
                Toolbar(selection: .constant(index), count: 3, pageDescription: { Text("Page \($0 + 1)") }) {}
            }
        }
    }
}
