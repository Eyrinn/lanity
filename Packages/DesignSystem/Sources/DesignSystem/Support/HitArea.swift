// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// The area that takes a touch on a control.
public enum TouchTarget {
    /// The smallest side of that area, in points. Apple asks for at least 44 by 44 points.
    public static let minimum: CGFloat = 44
}

extension View {
    /// Lets the view take a touch anywhere in an area of at least 44 by 44 points around its
    /// centre. The view keeps the size it is drawn and laid out at.
    func minimumHitArea() -> some View {
        modifier(MinimumHitArea())
    }
}

private struct MinimumHitArea: ViewModifier {
    @State private var size = CGSize.zero

    func body(content: Content) -> some View {
        let horizontal = max(0, (TouchTarget.minimum - size.width) / 2)
        let vertical = max(0, (TouchTarget.minimum - size.height) / 2)
        content
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
            .padding(.horizontal, horizontal)
            .padding(.vertical, vertical)
            .contentShape(Rectangle())
            .padding(.horizontal, -horizontal)
            .padding(.vertical, -vertical)
    }
}
