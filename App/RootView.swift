// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// The three pages the user swipes between, under the top bar.
///
/// The pages sit side by side in a horizontal pager, in the order More to come, Day, Habits,
/// and the app opens on Day. The top bar stays in place over the pager: its dots follow the
/// page on the screen, a tap on a dot moves to its page, and its settings button opens the
/// settings sheet. When the page changes, VoiceOver announces its name and its position.
struct RootView: View {
    @State private var page: Page?
    @State private var isSettingsPresented: Bool
    @State private var safeArea = EdgeInsets()

    /// - Parameters:
    ///   - startPage: The page the app opens on.
    ///   - sheet: A sheet from a Debug launch argument. Any sheet opens the settings sheet at
    ///     launch, which is the only sheet the app has.
    init(startPage: Page = .start, sheet: LaunchOptions.Sheet? = nil) {
        _page = State(initialValue: startPage)
        _isSettingsPresented = State(initialValue: sheet != nil)
    }

    /// The page on the screen.
    var currentPage: Page { page ?? .start }

    var body: some View {
        let insets = PageInsets(safeArea: safeArea)
        // The pages run from edge to edge of the screen and set their own insets, which take
        // the safe area into account. The safe area is read here, outside the part that
        // ignores it.
        ZStack {
            Tokens.Theme.bgCanvas
                .ignoresSafeArea()
            VStack(spacing: Tokens.Dimension.space16) {
                Toolbar(
                    selection: pageIndex,
                    count: Page.allCases.count,
                    pageDescription: { Text(Page(index: $0)?.accessibilityDescription ?? "") },
                    onSettings: { isSettingsPresented = true }
                )
                .padding(.horizontal, insets.sides)
                pager(insets: insets)
            }
            .padding(.top, insets.top)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
        }
        .onGeometryChange(for: EdgeInsets.self) { $0.safeAreaInsets } action: { safeArea = $0 }
        .onChange(of: page) { _, newPage in
            guard let newPage else { return }
            AccessibilityNotification.Announcement(newPage.accessibilityDescription).post()
        }
        .sheet(isPresented: $isSettingsPresented) {
            SettingsSheet()
        }
    }

    private func pager(insets: PageInsets) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(Page.allCases) { page in
                    content(of: page)
                        .padding(.horizontal, insets.sides)
                        .padding(.bottom, insets.bottom)
                        .containerRelativeFrame([.horizontal, .vertical])
                        .id(page)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
        .scrollContentBackground(.hidden)
    }

    @ViewBuilder private func content(of page: Page) -> some View {
        switch page {
        case .more:
            MoreToComePage()
        case .day, .habits:
            // Their own screens fill these pages; until then they are the empty canvas.
            Color.clear
        }
    }

    /// The current page as the index the top bar works with. Setting it moves the pager.
    private var pageIndex: Binding<Int> {
        Binding {
            currentPage.index
        } set: { index in
            page = Page(index: index) ?? currentPage
        }
    }
}

#Preview("Light") {
    RootView()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    RootView()
        .preferredColorScheme(.dark)
}
