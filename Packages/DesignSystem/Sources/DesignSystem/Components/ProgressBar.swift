// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// An 8-point track that fills from the leading edge in proportion to a value from 0 to 1.
///
/// It is not interactive. VoiceOver reads the value as a percentage.
public struct ProgressBar: View {
    private let value: Double

    /// - Parameter value: The part done, from 0 to 1. A value outside that range is drawn at
    ///   the nearest end.
    public init(value: Double) {
        self.value = min(max(value, 0), 1)
    }

    public var body: some View {
        LeadingFraction(fraction: value) {
            if value > 0 {
                Capsule().fill(Tokens.Theme.progressFill)
            }
        }
        .frame(height: 8)
        .frame(maxWidth: .infinity)
        .background(Tokens.Theme.progressTrack, in: Capsule())
        .clipShape(Capsule())
        .accessibilityElement()
        .accessibilityValue(Text(value, format: .percent.precision(.fractionLength(0))))
    }
}

/// Gives its one subview the leading part of its own width, and its whole height.
private struct LeadingFraction: Layout {
    let fraction: Double

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews {
            subview.place(
                at: bounds.origin,
                anchor: .topLeading,
                proposal: ProposedViewSize(width: bounds.width * fraction, height: bounds.height)
            )
        }
    }
}

#Preview("Light") {
    ProgressBarPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ProgressBarPreview()
        .preferredColorScheme(.dark)
}

private struct ProgressBarPreview: View {
    var body: some View {
        PreviewSurface {
            ForEach([0, 0.25, 0.33, 0.5, 0.67, 0.75, 1], id: \.self) { value in
                ProgressBar(value: value)
            }
        }
    }
}
