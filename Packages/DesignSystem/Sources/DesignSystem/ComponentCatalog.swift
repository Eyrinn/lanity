// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// A selection of the shared components on one page, in their main states. It exists for its
/// previews, which show the components in light and in dark. It does not show every component
/// or every state: the previews in each component's own file show it in more states.
struct ComponentCatalog: View {
    @State private var segment = "Active"
    @State private var goal = 2
    @State private var full = 7
    @State private var monday = true
    @State private var tuesday = false
    @State private var reminders = true
    @State private var sounds = false

    var body: some View {
        PreviewSurface {
            VStack(alignment: .leading, spacing: Tokens.Dimension.space24) {
                section("Navigation") {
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
                    }
                    HStack(spacing: Tokens.Dimension.space8) {
                        Badge("Backfilled", icon: .arrowUturnBackward, iconLabel: "Past day", tone: .neutral)
                        Badge("Backfilled", icon: .arrowUturnBackward, iconLabel: "Past day", tone: .accent)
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
            }
        }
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
