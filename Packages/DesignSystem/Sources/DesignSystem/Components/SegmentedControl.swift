// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// A pill-shaped control that picks one of two or three options.
///
/// Each option is a button that takes a touch over 44 points. VoiceOver reads the selected one
/// as selected. A disabled control is drawn in the disabled colours.
public struct SegmentedControl<Value: Hashable>: View {
    @Binding private var selection: Value
    private let options: [Value]
    private let title: (Value) -> LocalizedStringKey

    @Environment(\.isEnabled) private var isEnabled

    /// - Parameters:
    ///   - selection: The selected option.
    ///   - options: The options, in the order they are shown.
    ///   - title: The text shown for an option.
    public init(
        selection: Binding<Value>,
        options: [Value],
        title: @escaping (Value) -> LocalizedStringKey
    ) {
        _selection = selection
        self.options = options
        self.title = title
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.self) { option in
                segment(option)
            }
        }
        .padding(Tokens.Dimension.space4)
        .background(isEnabled ? Tokens.Theme.controlFill : Tokens.Theme.disabledFill, in: Capsule())
        .accessibilityElement(children: .contain)
    }

    private func segment(_ option: Value) -> some View {
        let isSelected = option == selection
        return Button {
            selection = option
        } label: {
            Text(title(option))
                .typography(
                    isSelected ? Tokens.Typography.iOSSubheadlineEmphasized : Tokens.Typography.iOSSubheadline
                )
                .lineLimit(1)
                .foregroundStyle(labelColor(isSelected: isSelected))
                .padding(.vertical, Tokens.Dimension.space4)
                .padding(.horizontal, Tokens.Dimension.space12)
                .frame(maxWidth: .infinity, minHeight: 28)
                .background {
                    if isSelected {
                        selectedBackground
                    }
                }
                .minimumHitArea()
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder private var selectedBackground: some View {
        if isEnabled {
            // The design draws this shadow in black in both themes; it has no colour token.
            Capsule()
                .fill(Tokens.Theme.controlSelected)
                .shadow(color: .black.opacity(0.1), radius: 1.5, x: 0, y: 1)
        } else {
            Capsule().fill(Tokens.Theme.disabledFill)
        }
    }

    private func labelColor(isSelected: Bool) -> Color {
        guard isEnabled else { return Tokens.Theme.disabledText }
        return isSelected ? Tokens.Theme.textPrimary : Tokens.Theme.textSecondary
    }
}

#Preview("Light") {
    SegmentedControlPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    SegmentedControlPreview()
        .preferredColorScheme(.dark)
}

private struct SegmentedControlPreview: View {
    @State private var two = "Active"
    @State private var three = "System"

    var body: some View {
        PreviewSurface {
            SegmentedControl(selection: $two, options: ["Active", "Archived"]) { LocalizedStringKey($0) }
            SegmentedControl(selection: $three, options: ["Light", "Dark", "System"]) { LocalizedStringKey($0) }
            SegmentedControl(selection: $three, options: ["Light", "Dark", "System"]) { LocalizedStringKey($0) }
                .disabled(true)
        }
    }
}
