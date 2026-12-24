// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// A section of an inset grouped list: an optional header above a card of rows.
///
/// Each row the content gives is one row of the card. A separator runs between two rows and
/// not after the last one. Put sections 24 points apart (`Tokens.Dimension.space24`).
public struct GroupedSection<Content: View>: View {
    private let header: SectionHeader?
    private let content: Content

    /// - Parameters:
    ///   - title: The header's title. With no title, the section has no header.
    ///   - icon: A glyph before the title.
    ///   - trailing: A short text at the end of the header, such as a count.
    public init(
        _ title: LocalizedStringKey? = nil,
        icon: Glyph? = nil,
        trailing: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        header = title.map { SectionHeader($0, icon: icon, trailing: trailing) }
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Dimension.space8) {
            if let header {
                header
            }
            Card {
                Group(subviews: content) { rows in
                    VStack(spacing: 0) {
                        ForEach(rows) { row in
                            row.overlay(alignment: .bottom) {
                                if row.id != rows.last?.id {
                                    Rectangle()
                                        .fill(Tokens.Theme.separator)
                                        .frame(height: 1)
                                        .padding(.leading, Tokens.Dimension.space16)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

/// The header of a section: a title, an optional glyph before it and an optional short text
/// at its end. VoiceOver reads the title as a heading.
public struct SectionHeader: View {
    private let title: LocalizedStringKey
    private let icon: Glyph?
    private let trailing: String?

    public init(_ title: LocalizedStringKey, icon: Glyph? = nil, trailing: String? = nil) {
        self.title = title
        self.icon = icon
        self.trailing = trailing
    }

    public var body: some View {
        HStack(spacing: Tokens.Dimension.space8) {
            if let icon {
                GlyphView(icon, side: 14)
                    .foregroundStyle(Tokens.Theme.iconAccent)
                    .accessibilityHidden(true)
            }
            Text(title)
                .typography(Tokens.Typography.iOSFootnoteEmphasized)
                .foregroundStyle(Tokens.Theme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            if let trailing {
                Text(trailing)
                    .typography(Tokens.Typography.iOSFootnote)
                    .foregroundStyle(Tokens.Theme.textTertiary)
            }
        }
        .padding(.horizontal, Tokens.Dimension.space4)
    }
}

/// The colours of a row's title and glyph.
public enum ListRowTone: Sendable {
    /// A title in the primary text colour.
    case standard
    /// A title and a glyph in the destructive colours, for an action such as delete.
    case destructive
    /// A title in the tertiary text colour, for a row that stands in for missing content.
    case placeholder
}

/// One row of a grouped list: an optional glyph, a title, and what the caller puts at its end.
///
/// The row is at least 52 points high. For a row that opens something, put it in a `Button`
/// with `.buttonStyle(.plain)`, with `RowChevron` or `RowValue` at its end: VoiceOver then reads
/// the title and the value together as one button. A disabled row is drawn in the disabled
/// colours.
public struct ListRow<Trailing: View>: View {
    public typealias Tone = ListRowTone

    private let title: LocalizedStringKey
    private let icon: Glyph?
    private let tone: Tone
    private let trailing: Trailing

    @Environment(\.isEnabled) private var isEnabled

    public init(
        _ title: LocalizedStringKey,
        icon: Glyph? = nil,
        tone: Tone = .standard,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.icon = icon
        self.tone = tone
        self.trailing = trailing()
    }

    public var body: some View {
        HStack(spacing: Tokens.Dimension.space12) {
            RowContent(title: title, icon: icon, tone: tone)
            trailing
        }
        .padding(.vertical, Tokens.Dimension.space12)
        .padding(.horizontal, Tokens.Dimension.space16)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }
}

extension ListRow where Trailing == EmptyView {
    public init(_ title: LocalizedStringKey, icon: Glyph? = nil, tone: Tone = .standard) {
        self.init(title, icon: icon, tone: tone) { EmptyView() }
    }
}

/// The glyph and the title of a row, which take the row's free width.
private struct RowContent: View {
    let title: LocalizedStringKey
    let icon: Glyph?
    let tone: ListRowTone

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: Tokens.Dimension.space12) {
            if let icon {
                GlyphView(icon, side: 20)
                    .foregroundStyle(iconColor)
                    .accessibilityHidden(true)
            }
            Text(title)
                .typography(Tokens.Typography.iOSBody)
                .foregroundStyle(titleColor)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var iconColor: Color {
        guard isEnabled else { return Tokens.Theme.disabledText }
        return tone == .destructive ? Tokens.Theme.iconDestructive : Tokens.Theme.iconAccent
    }

    private var titleColor: Color {
        guard isEnabled else { return Tokens.Theme.disabledText }
        switch tone {
        case .standard: return Tokens.Theme.textPrimary
        case .destructive: return Tokens.Theme.textDestructive
        case .placeholder: return Tokens.Theme.textTertiary
        }
    }
}

/// The chevron at the end of a row that opens a page.
public struct RowChevron: View {
    @Environment(\.isEnabled) private var isEnabled

    public init() {}

    public var body: some View {
        GlyphView(.chevronRight, side: 14)
            .foregroundStyle(isEnabled ? Tokens.Theme.iconSecondary : Tokens.Theme.disabledText)
            .accessibilityHidden(true)
    }
}

/// The current value at the end of a row, followed by a chevron, such as "System".
public struct RowValue: View {
    private let value: String

    @Environment(\.isEnabled) private var isEnabled

    public init(_ value: String) {
        self.value = value
    }

    public var body: some View {
        HStack(spacing: Tokens.Dimension.space12) {
            Text(value)
                .typography(Tokens.Typography.iOSBody)
                .lineLimit(1)
                .foregroundStyle(isEnabled ? Tokens.Theme.textSecondary : Tokens.Theme.disabledText)
            RowChevron()
        }
    }
}

/// A row with a switch at its end. A tap anywhere on the row flips the switch, and VoiceOver
/// reads the row as one switch with the row's title.
public struct ToggleRow: View {
    private let title: LocalizedStringKey
    private let icon: Glyph?
    @Binding private var isOn: Bool

    public init(_ title: LocalizedStringKey, icon: Glyph? = nil, isOn: Binding<Bool>) {
        self.title = title
        self.icon = icon
        _isOn = isOn
    }

    public var body: some View {
        Toggle(isOn: $isOn) {
            RowContent(title: title, icon: icon, tone: .standard)
        }
        .toggleStyle(ToggleRowStyle())
    }
}

/// Lays out a toggle row: its label, then its switch, with the row's padding and height.
private struct ToggleRowStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        ToggleRowBody(configuration: configuration)
    }
}

private struct ToggleRowBody: View {
    let configuration: ToggleStyleConfiguration

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: Tokens.Dimension.space12) {
            configuration.label
            RowSwitch(isOn: configuration.isOn)
        }
        .padding(.vertical, Tokens.Dimension.space12)
        .padding(.horizontal, Tokens.Dimension.space16)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
        .onTapGesture {
            guard isEnabled else { return }
            configuration.isOn.toggle()
        }
        .animation(.snappy(duration: 0.2), value: configuration.isOn)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) {
                configuration.label
            }
            .toggleStyle(.switch)
        }
    }
}

/// The switch of a toggle row, 52 by 32 points, drawn in the toggle colours.
///
/// On, the track takes the on colour and the knob sits at the trailing end. Off, the track takes
/// the off colour and the knob sits at the leading end. Disabled, the track takes the disabled
/// fill and the knob keeps its colour.
private struct RowSwitch: View {
    let isOn: Bool

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Capsule()
            .fill(trackColor)
            .overlay {
                if isOn && isEnabled {
                    Capsule().strokeBorder(Tokens.Theme.accentStroke, lineWidth: 1)
                }
            }
            .overlay(alignment: isOn ? .trailing : .leading) {
                // The design draws this shadow in black in both themes; it has no colour token.
                Circle()
                    .fill(Tokens.Theme.toggleKnob)
                    .frame(width: 24, height: 24)
                    .shadow(color: .black.opacity(0.18), radius: 2, x: 0, y: 2)
                    .padding(Tokens.Dimension.space4)
            }
            .frame(width: 52, height: 32)
            .accessibilityHidden(true)
    }

    private var trackColor: Color {
        guard isEnabled else { return Tokens.Theme.disabledFill }
        return isOn ? Tokens.Theme.toggleOn : Tokens.Theme.toggleOff
    }
}

/// A row of a list of choices. The chosen row has a checkmark at its end, and VoiceOver reads
/// it as selected. A disabled row draws its checkmark in the disabled colour too.
public struct CheckRow: View {
    private let title: LocalizedStringKey
    private let icon: Glyph?
    private let isSelected: Bool
    private let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    public init(
        _ title: LocalizedStringKey,
        icon: Glyph? = nil,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            ListRow(title, icon: icon) {
                if isSelected {
                    GlyphView(.checkmark, side: 18)
                        .foregroundStyle(isEnabled ? Tokens.Theme.iconAccent : Tokens.Theme.disabledText)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview("Light") {
    GroupedSectionPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    GroupedSectionPreview()
        .preferredColorScheme(.dark)
}

private struct GroupedSectionPreview: View {
    @State private var reminders = true
    @State private var sounds = false
    @State private var goal = 2
    @State private var language = "English"

    var body: some View {
        PreviewSurface {
            VStack(spacing: Tokens.Dimension.space24) {
                GroupedSection("Settings", icon: .gear, trailing: "5") {
                    Button {} label: {
                        ListRow("Theme", icon: .theme) { RowValue("System") }
                    }
                    .buttonStyle(.plain)
                    Button {} label: {
                        ListRow("About", icon: .gear) { RowChevron() }
                    }
                    .buttonStyle(.plain)
                    ToggleRow("Reminders", icon: .gear, isOn: $reminders)
                    ToggleRow("Sounds", icon: .bell, isOn: $sounds)
                    ListRow("Daily goal") {
                        ValueStepper("Daily goal", value: $goal, in: 1...9)
                    }
                    ListRow("No habits yet", tone: .placeholder)
                }
                GroupedSection("Language") {
                    ForEach(["English", "Ukrainian"], id: \.self) { name in
                        CheckRow(LocalizedStringKey(name), isSelected: name == language) {
                            language = name
                        }
                    }
                }
                GroupedSection {
                    Button {} label: {
                        ListRow("Delete habit", icon: .trash, tone: .destructive)
                    }
                    .buttonStyle(.plain)
                }
                GroupedSection("Disabled") {
                    Button {} label: {
                        ListRow("Theme", icon: .theme) { RowValue("System") }
                    }
                    .buttonStyle(.plain)
                    ToggleRow("Reminders", icon: .gear, isOn: $reminders)
                }
                .disabled(true)
            }
        }
    }
}
