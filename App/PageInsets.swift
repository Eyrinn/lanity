// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// The space between the edges of the screen and a page's content.
///
/// A phone with a Home button, such as a 375 by 667 point screen, has no bottom safe area,
/// and its pages take the compact insets: 32 points at the top, 20 at the sides and the
/// bottom. Every other phone takes 60 at the top, 24 at the sides and 40 at the bottom. The
/// top and the bottom inset are never smaller than the safe area at that edge.
struct PageInsets: Equatable {
    let top: CGFloat
    let sides: CGFloat
    let bottom: CGFloat

    /// - Parameter safeArea: The safe area insets of the screen.
    init(safeArea: EdgeInsets) {
        let compact = safeArea.bottom == 0
        top = max(compact ? Tokens.Dimension.space32 : Tokens.Dimension.space60, safeArea.top)
        sides = compact ? Tokens.Dimension.space20 : Tokens.Dimension.space24
        bottom = max(compact ? Tokens.Dimension.space20 : Tokens.Dimension.space40, safeArea.bottom)
    }
}
