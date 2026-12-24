// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// Every shared component on one page, in its main states, and every glyph. It exists for its
/// previews, which show the components in light and in dark, and for the package's
/// `render-token-catalog` tool, which draws it into an image with `--components`. It does not
/// show every state: the previews in each component's own file show more of them.
public struct ComponentCatalog: View {
    private let scrolls: Bool

    @State private var segment = "Active"
    @State private var goal = 2
    @State private var full = 7
    @State private var monday = true
    @State private var tuesday = false
    @State private var reminders = true
    @State private var sounds = false

    /// - Parameter scrolls: Whether the page scrolls. `ImageRenderer` draws nothing inside a
    ///   scroll view, so a page drawn into an image is made with `false`, at its full height.
    public init(scrolls: Bool = true) {
        self.scrolls = scrolls
    }

    public var body: some View {
        PreviewSurface(scrolls: scrolls) {
            VStack(alignment: .leading, spacing: Tokens.Dimension.space24) {
                section("Navigation") {
                    ForEach(0..<3, id: \.self) { index in
                        Toolbar(selection: .constant(index), count: 3,
                                pageDescription: { Text("Page \($0 + 1)") }) {}
                    }
                    NavigationBar("Habits", leading: .back {}, confirm: HeaderAction("Edit") {})
                    SheetHeader(
                        "Correct today",
                        cancel: HeaderAction("Cancel") {},
                        confirm: HeaderAction("Save") {}
                    )
                    SheetHeader(
                        "Correct today",
                        cancel: HeaderAction("Cancel") {},
                        confirm: HeaderAction("Save", isEnabled: false) {}
                    )
                }
                section("Buttons") {
                    HStack(spacing: Tokens.Dimension.space8) {
                        Button("Add habit") {}.buttonStyle(.filled)
                        Button("Restore") {}.buttonStyle(.tinted)
                        Button("Restore") {}.buttonStyle(.tinted(.compact))
                    }
                    HStack(spacing: Tokens.Dimension.space8) {
                        Button("Add habit") {}.buttonStyle(.filled)
                        Button("Restore") {}.buttonStyle(.tinted)
                    }
                    .disabled(true)
                    HStack(spacing: Tokens.Dimension.space8) {
                        Button("Add habit") {}.buttonStyle(.plainText)
                        Button("Delete") {}.buttonStyle(.destructive)
                    }
                    HStack(spacing: Tokens.Dimension.space8) {
                        Button("Add habit") {}.buttonStyle(.plainText)
                        Button("Delete") {}.buttonStyle(.destructive)
                    }
                    .disabled(true)
                    HStack(spacing: Tokens.Dimension.space8) {
                        IconButton(.gear, label: "Settings", style: .glass) {}
                        IconButton(.plus, label: "Add", style: .accent) {}
                        IconButton(.xmark, label: "Close", style: .plain) {}
                        IconButton(.plus, label: "Add", style: .accent) {}
                            .disabled(true)
                    }
                }
                section("Controls") {
                    SegmentedControl(selection: $segment, options: ["Active", "Archived"]) {
                        LocalizedStringKey($0)
                    }
                    HStack(spacing: Tokens.Dimension.space8) {
                        ValueStepper("Daily goal", value: $goal, in: 1...7)
                        ValueStepper("Daily goal", value: $full, in: 1...7)
                    }
                    ProgressBar(value: 0.5)
                    HStack(spacing: Tokens.Dimension.space8) {
                        DayChip("M", accessibilityName: "Monday", isOn: $monday)
                        DayChip("T", accessibilityName: "Tuesday", isOn: $tuesday)
                        DayChip("W", accessibilityName: "Wednesday", isOn: .constant(true))
                            .disabled(true)
                        DayChip("T", accessibilityName: "Thursday", isOn: .constant(false))
                            .disabled(true)
                    }
                    HStack(spacing: Tokens.Dimension.space8) {
                        Badge("Backfilled", icon: .arrowUturnBackward, iconLabel: "Past day", tone: .neutral)
                        Badge("Backfilled", icon: .arrowUturnBackward, iconLabel: "Past day", tone: .accent)
                        Badge("Backfilled", icon: .arrowUturnBackward, iconLabel: "Past day", tone: .done)
                    }
                }
                section("Lists") {
                    GroupedSection("Settings", trailing: "4") {
                        Button {} label: {
                            ListRow("Theme", icon: .theme) { RowValue("System") }
                        }
                        .buttonStyle(.plain)
                        ToggleRow("Reminders", icon: .gear, isOn: $reminders)
                        ToggleRow("Sounds", icon: .bell, isOn: $sounds)
                        ListRow("Daily goal") {
                            ValueStepper("Daily goal", value: $goal, in: 1...7)
                        }
                        CheckRow("Light", icon: .theme, isSelected: true) {}
                        ListRow("Delete habit", icon: .trash, tone: .destructive)
                    }
                }
                section("Habit") {
                    HStack(spacing: Tokens.Dimension.space12) {
                        EmojiTile("🦷", size: .medium, tone: .accent)
                        EmojiTile("🦷", size: .medium, tone: .done)
                        EmojiTile("🦷", size: .large, tone: .neutral)
                    }
                    Card {
                        Text("A card")
                            .typography(Tokens.Typography.iOSBody)
                            .foregroundStyle(Tokens.Theme.textPrimary)
                            .padding(Tokens.Dimension.space16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                section("Glyphs") {
                    Grid(alignment: .leading, horizontalSpacing: Tokens.Dimension.space8,
                         verticalSpacing: Tokens.Dimension.space12) {
                        ForEach(Self.glyphRows, id: \.first) { row in
                            GridRow {
                                ForEach(row, id: \.self) { glyph in
                                    VStack(spacing: Tokens.Dimension.space4) {
                                        GlyphView(glyph, side: 24)
                                            .foregroundStyle(Tokens.Theme.textPrimary)
                                        Text(glyph.name)
                                            .typography(Tokens.Typography.iOSCaption2)
                                            .foregroundStyle(Tokens.Theme.textSecondary)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.6)
                                    }
                                    .frame(width: 80)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    /// Every glyph, four to a row.
    private static let glyphRows: [[Glyph]] = stride(from: 0, to: Glyph.allCases.count, by: 4).map {
        Array(Glyph.allCases[$0..<min($0 + 4, Glyph.allCases.count)])
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Dimension.space12) {
            Text(title)
                .typography(Tokens.Typography.displayCard)
                .foregroundStyle(Tokens.Theme.textPrimary)
            content()
        }
    }
}

#Preview("Light") {
    ComponentCatalog()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ComponentCatalog()
        .preferredColorScheme(.dark)
}
