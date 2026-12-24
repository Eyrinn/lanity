// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// A pill-shaped button: filled with the accent colour, tinted with it, plain text in it, or
/// tinted with the destructive colour.
///
/// The regular size is 48 points high. The compact size is 36 points high and still takes a
/// touch over 44 points. A pressed filled button is drawn with the pressed accent fill, and a
/// pressed button of another variant fades, because the design has no pressed colour for it.
/// A disabled button is drawn in the disabled colours; a disabled plain button has no fill.
/// Use it through `.buttonStyle(.filled)`, `.buttonStyle(.tinted)`,
/// `.buttonStyle(.tinted(.compact))`, `.buttonStyle(.plainText)` or
/// `.buttonStyle(.destructive)`.
public struct PillButtonStyle: ButtonStyle {
    public enum Variant: Sendable {
        /// The accent colour as the fill, for the main action.
        case filled
        /// A tint of the accent colour as the fill, for a second action.
        case tinted
        /// No fill and accent text, for a quiet action.
        case plain
        /// A tint of the destructive colour as the fill and destructive text, for an action
        /// that removes something.
        case destructive
    }

    public enum Size: Sendable {
        /// 48 points high.
        case regular
        /// 36 points high.
        case compact
    }

    private let variant: Variant
    private let size: Size

    public init(_ variant: Variant, size: Size = .regular) {
        self.variant = variant
        self.size = size
    }

    public func makeBody(configuration: Configuration) -> some View {
        PillButton(configuration: configuration, variant: variant, size: size)
    }

    /// The fill of a button of the given variant and state.
    static func fill(of variant: Variant, isEnabled: Bool, isPressed: Bool) -> Color {
        if variant == .plain { return .clear }
        guard isEnabled else { return Tokens.Theme.disabledFill }
        switch variant {
        case .filled: return isPressed ? Tokens.Theme.accentFillPressed : Tokens.Theme.accentFill
        case .tinted: return Tokens.Theme.accentTint
        case .plain: return .clear
        case .destructive: return Tokens.Theme.statusDestructiveTint
        }
    }
}

extension ButtonStyle where Self == PillButtonStyle {
    /// A 48-point pill filled with the accent colour.
    public static var filled: PillButtonStyle { PillButtonStyle(.filled) }

    /// A 48-point pill tinted with the accent colour.
    public static var tinted: PillButtonStyle { PillButtonStyle(.tinted) }

    /// A pill tinted with the accent colour, in the given size.
    public static func tinted(_ size: PillButtonStyle.Size) -> PillButtonStyle {
        PillButtonStyle(.tinted, size: size)
    }

    /// A 48-point pill with no fill and accent text. It is not named `plain`, because SwiftUI
    /// already has `.buttonStyle(.plain)`.
    public static var plainText: PillButtonStyle { PillButtonStyle(.plain) }

    /// A 48-point pill tinted with the destructive colour.
    public static var destructive: PillButtonStyle { PillButtonStyle(.destructive) }
}

private struct PillButton: View {
    let configuration: ButtonStyleConfiguration
    let variant: PillButtonStyle.Variant
    let size: PillButtonStyle.Size

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: Tokens.Dimension.space8) {
            configuration.label
        }
        .typography(Tokens.Typography.iOSSubheadlineEmphasized)
        .lineLimit(1)
        .foregroundStyle(foreground)
        .padding(.vertical, size == .regular ? Tokens.Dimension.space12 : Tokens.Dimension.space8)
        .padding(.horizontal, size == .regular ? Tokens.Dimension.space20 : Tokens.Dimension.space16)
        .frame(minHeight: size == .regular ? 48 : 36)
        .background(
            PillButtonStyle.fill(of: variant, isEnabled: isEnabled, isPressed: configuration.isPressed),
            in: Capsule()
        )
        .overlay {
            if isEnabled && variant == .filled {
                Capsule().strokeBorder(Tokens.Theme.accentStroke, lineWidth: 1)
            }
        }
        .opacity(variant != .filled && configuration.isPressed ? 0.7 : 1)
        .minimumHitArea()
    }

    private var foreground: Color {
        guard isEnabled else { return Tokens.Theme.disabledText }
        switch variant {
        case .filled: return Tokens.Theme.textOnAccent
        case .tinted, .plain: return Tokens.Theme.textAccent
        case .destructive: return Tokens.Theme.textDestructive
        }
    }
}

#Preview("Light") {
    PillButtonPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    PillButtonPreview()
        .preferredColorScheme(.dark)
}

private struct PillButtonPreview: View {
    var body: some View {
        PreviewSurface {
            Button("Add habit") {}
                .buttonStyle(.filled)
            Button {} label: {
                Label {
                    Text("Add habit")
                } icon: {
                    GlyphView(.plus, side: 16)
                }
            }
            .buttonStyle(.filled)
            Button("Add habit") {}
                .buttonStyle(.filled)
                .disabled(true)
            Button("Restore") {}
                .buttonStyle(.tinted)
            Button("Restore") {}
                .buttonStyle(.tinted)
                .disabled(true)
            Button("Restore") {}
                .buttonStyle(.tinted(.compact))
            Button("Add habit") {}
                .buttonStyle(.plainText)
            Button("Add habit") {}
                .buttonStyle(.plainText)
                .disabled(true)
            Button("Delete habit") {}
                .buttonStyle(.destructive)
            Button("Delete habit") {}
                .buttonStyle(.destructive)
                .disabled(true)
        }
    }
}
