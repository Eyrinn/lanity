// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// A 40-point square that turns one weekday on or off, such as in a habit's schedule.
///
/// It shows a short label, such as "M", and VoiceOver reads the full weekday name instead.
/// It takes a touch over 44 points. A disabled chip is drawn in the disabled colours, and a
/// selected disabled chip keeps a thin outline, so its selection stays visible.
public struct DayChip: View {
    private let label: LocalizedStringKey
    private let accessibilityName: LocalizedStringKey
    @Binding private var isOn: Bool

    @Environment(\.isEnabled) private var isEnabled

    /// - Parameters:
    ///   - label: The short label shown, such as "M".
    ///   - accessibilityName: The weekday's full name, which VoiceOver reads, such as "Monday".
    ///   - isOn: Whether the weekday is selected.
    public init(_ label: LocalizedStringKey, accessibilityName: LocalizedStringKey, isOn: Binding<Bool>) {
        self.label = label
        self.accessibilityName = accessibilityName
        _isOn = isOn
    }

    public var body: some View {
        Button {
            isOn.toggle()
        } label: {
            Text(label)
                .typography(Tokens.Typography.iOSFootnoteEmphasized)
                .lineLimit(1)
                .foregroundStyle(labelColor)
                .frame(minWidth: 40, minHeight: 40)
                .background(fill, in: shape)
                .overlay {
                    if let stroke {
                        shape.strokeBorder(stroke, lineWidth: 1)
                    }
                }
                .minimumHitArea()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityName)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Tokens.Dimension.radius16, style: .continuous)
    }

    private var fill: Color {
        switch (isEnabled, isOn) {
        case (false, _): Tokens.Theme.disabledFill
        case (true, true): Tokens.Theme.accentFill
        case (true, false): Tokens.Theme.controlFill
        }
    }

    private var stroke: Color? {
        switch (isEnabled, isOn) {
        case (true, true): Tokens.Theme.accentStroke
        case (false, true): Tokens.Theme.disabledText
        case (_, false): nil
        }
    }

    private var labelColor: Color {
        switch (isEnabled, isOn) {
        case (false, _): Tokens.Theme.disabledText
        case (true, true): Tokens.Theme.textOnAccent
        case (true, false): Tokens.Theme.textSecondary
        }
    }
}

#Preview("Light") {
    DayChipPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    DayChipPreview()
        .preferredColorScheme(.dark)
}

private struct DayChipPreview: View {
    @State private var monday = true
    @State private var tuesday = false

    var body: some View {
        PreviewSurface {
            HStack(spacing: Tokens.Dimension.space8) {
                DayChip("M", accessibilityName: "Monday", isOn: $monday)
                DayChip("T", accessibilityName: "Tuesday", isOn: $tuesday)
            }
            HStack(spacing: Tokens.Dimension.space8) {
                DayChip("M", accessibilityName: "Monday", isOn: $monday)
                DayChip("T", accessibilityName: "Tuesday", isOn: $tuesday)
            }
            .disabled(true)
        }
    }
}
