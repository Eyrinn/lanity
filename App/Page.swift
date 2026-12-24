// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Foundation

/// The pages the user swipes between, from left to right.
enum Page: String, CaseIterable, Identifiable, Hashable, Sendable {
    case more
    case day
    case habits

    /// The page the app opens on.
    static let start = Page.day

    var id: Self { self }

    /// The position of the page from the left, from 0.
    var index: Int { Self.allCases.firstIndex(of: self) ?? 0 }

    /// The page at `index` from the left, or nil when there is none.
    init?(index: Int) {
        guard Self.allCases.indices.contains(index) else { return nil }
        self = Self.allCases[index]
    }

    /// The name of the page.
    var name: String {
        switch self {
        case .more: String(localized: "More to come")
        case .day: String(localized: "Day")
        case .habits: String(localized: "Habits")
        }
    }

    /// What VoiceOver reads for the page: its name and its position, such as
    /// "Day, page 2 of 3".
    var accessibilityDescription: String {
        String(localized: "\(name), page \(index + 1) of \(Self.allCases.count)")
    }
}
