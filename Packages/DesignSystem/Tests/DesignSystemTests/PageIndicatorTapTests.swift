// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

#if os(macOS)
import AppKit
@testable import DesignSystem
import SwiftUI
import Testing

/// Taps on a page indicator, sent as clicks to a window on a Mac. The indicator lays out
/// the same way on iPhone, so the clicks land on the same dots as taps would.
@MainActor
@Suite(.serialized)
struct PageIndicatorTapTests {
    /// The current page, which the indicator reads and sets.
    private final class Selection {
        var index: Int

        init(_ index: Int) {
            self.index = index
        }
    }

    /// The space around the indicator in the window, in points.
    private let margin: CGFloat = 20

    /// The window that holds an indicator of three pages, on the page at `index`.
    private func window(showing selection: Selection) -> NSWindow {
        _ = NSApplication.shared
        let indicator = PageIndicator(
            selection: Binding(get: { selection.index }, set: { selection.index = $0 }),
            count: 3
        ) { Text("Page \($0 + 1)") }
        let host = NSHostingView(rootView: indicator.padding(margin))
        host.frame = NSRect(origin: .zero, size: host.fittingSize)
        let window = NSWindow(
            contentRect: host.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.contentView = host
        window.orderFrontRegardless()
        window.makeKey()
        window.layoutIfNeeded()
        host.layoutSubtreeIfNeeded()
        return window
    }

    /// Clicks the window at `x` points from the indicator's leading edge, and `y` points above
    /// the indicator's middle.
    private func click(_ window: NSWindow, atIndicatorX x: CGFloat, y: CGFloat = 0) async {
        let height = window.contentView?.frame.height ?? 0
        let point = NSPoint(x: margin + x, y: height / 2 + y)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = NSEvent.mouseEvent(
                with: type,
                location: point,
                modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber,
                context: nil,
                eventNumber: 0,
                clickCount: 1,
                pressure: type == .leftMouseDown ? 1 : 0
            )
            if let event {
                window.sendEvent(event)
            }
            try? await Task.sleep(for: .milliseconds(50))
        }
        try? await Task.sleep(for: .milliseconds(100))
    }

    // The capsule is a 1 point border and 12 points of padding, then the dots, 4 points apart,
    // then 12 points of padding and the border. The dot of the current page is 18 points wide
    // and the others 6 points.

    @Test func aTapOnTheMiddleDotMovesToTheMiddlePage() async {
        let selection = Selection(0)
        let window = window(showing: selection)
        // The middle dot spans 35 to 41 on the first page.
        await click(window, atIndicatorX: 38)
        #expect(selection.index == 1)
    }

    @Test func aTapNearTheTopOrTheBottomOfTheTapAreaShowsItsPage() async {
        // Each tap area is 44 points high, so it reaches 22 points above and below the middle
        // of the dots.
        for y: CGFloat in [21.5, -21.5] {
            let selection = Selection(0)
            let window = window(showing: selection)
            await click(window, atIndicatorX: 38, y: y)
            #expect(selection.index == 1)
        }
    }

    @Test func aTapOnTheMarkedDotOfTheFirstPageStaysOnIt() async {
        let selection = Selection(0)
        let window = window(showing: selection)
        // The marked dot spans 13 to 31 on the first page; its centre is at 22.
        await click(window, atIndicatorX: 22)
        #expect(selection.index == 0)
    }

    @Test func aTapOnTheMarkedDotOfTheLastPageStaysOnIt() async {
        let selection = Selection(2)
        let window = window(showing: selection)
        // The marked dot spans 33 to 51 on the last page; its centre is at 42.
        await click(window, atIndicatorX: 42)
        #expect(selection.index == 2)
    }
}
#endif
