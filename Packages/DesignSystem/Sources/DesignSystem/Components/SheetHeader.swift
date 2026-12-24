// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// A text action at one end of a sheet header or a navigation bar, such as "Cancel" or "Save".
public struct HeaderAction {
    let title: LocalizedStringKey
    let isEnabled: Bool
    let action: () -> Void

    /// - Parameters:
    ///   - title: The text of the action.
    ///   - isEnabled: Whether the action can be taken now. A disabled action is drawn in the
    ///     disabled colour, and VoiceOver reports it as dimmed.
    public init(_ title: LocalizedStringKey, isEnabled: Bool = true, action: @escaping () -> Void) {
        self.title = title
        self.isEnabled = isEnabled
        self.action = action
    }
}

/// The top of a sheet: a grabber, then a cancel action, a title and a confirm action.
///
/// The title stays centred on the sheet whatever the widths of the two actions, and when one
/// of them is missing. When it does not fit there, as at the largest text sizes, it takes the
/// space between the actions instead. It is one line, and a title too long for the space it
/// gets ends with an ellipsis. VoiceOver reads the title as a heading.
///
/// The header draws its own grabber, so a sheet that shows it hides the system's drag
/// indicator with `.presentationDragIndicator(.hidden)`.
public struct SheetHeader: View {
    private let title: LocalizedStringKey
    private let cancel: HeaderAction?
    private let confirm: HeaderAction?
    private let showsGrabber: Bool

    public init(
        _ title: LocalizedStringKey,
        cancel: HeaderAction? = nil,
        confirm: HeaderAction? = nil,
        showsGrabber: Bool = true
    ) {
        self.title = title
        self.cancel = cancel
        self.confirm = confirm
        self.showsGrabber = showsGrabber
    }

    public var body: some View {
        VStack(spacing: Tokens.Dimension.space12) {
            if showsGrabber {
                Capsule()
                    .fill(Tokens.Theme.borderStrong)
                    .frame(width: 36, height: 5)
                    .accessibilityHidden(true)
            }
            CenteredTitleLayout {
                HeaderActionButton(action: cancel, typography: Tokens.Typography.iOSBody)
                BarTitle(title)
                HeaderActionButton(action: confirm, typography: Tokens.Typography.iOSHeadline)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// The title of a sheet header or a navigation bar: one line that ends with an ellipsis when
/// it is too long, read by VoiceOver as a heading.
struct BarTitle: View {
    private let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .typography(Tokens.Typography.iOSHeadline)
            .foregroundStyle(Tokens.Theme.textPrimary)
            .lineLimit(1)
            .truncationMode(.tail)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A text action that takes a touch over 44 points, or nothing when there is no action.
struct HeaderActionButton: View {
    let action: HeaderAction?
    let typography: TypographyToken

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        if let action {
            Button(action: action.action) {
                Text(action.title)
                    .typography(typography)
                    .lineLimit(1)
                    .fixedSize()
                    .foregroundStyle(
                        isEnabled && action.isEnabled ? Tokens.Theme.textAccent : Tokens.Theme.disabledText
                    )
                    .minimumHitArea()
            }
            .buttonStyle(.plain)
            .disabled(!action.isEnabled)
        } else {
            Color.clear.frame(width: 0, height: 0)
        }
    }
}

#Preview("Light") {
    SheetHeaderPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    SheetHeaderPreview()
        .preferredColorScheme(.dark)
}

private struct SheetHeaderPreview: View {
    var body: some View {
        PreviewSurface {
            SheetHeader("Correct today", cancel: HeaderAction("Cancel") {}, confirm: HeaderAction("Save") {})
            SheetHeader(
                "Correct today",
                cancel: HeaderAction("Cancel") {},
                confirm: HeaderAction("Save", isEnabled: false) {}
            )
            SheetHeader("Correct today", cancel: HeaderAction("Cancel") {})
            SheetHeader(
                "A title much too long for the space between the two actions",
                cancel: HeaderAction("Cancel") {},
                confirm: HeaderAction("Save") {}
            )
        }
    }
}
