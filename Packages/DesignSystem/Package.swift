// swift-tools-version: 6.0
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import PackageDescription

// DesignSystem holds the design tokens. It imports SwiftUI, and UIKit or AppKit so that
// each colour follows the light or dark appearance. It knows nothing about the app's data.
let package = Package(
    name: "DesignSystem",
    platforms: [
        .iOS(.v18),
        // macOS only lets `swift build` and `swift test` run the package on a Mac.
        .macOS(.v15),
    ],
    products: [
        .library(name: "DesignSystem", targets: ["DesignSystem"]),
        // Draws the token catalog in light and in dark into one PNG, on a Mac.
        .executable(name: "render-token-catalog", targets: ["RenderTokenCatalog"]),
    ],
    targets: [
        .target(name: "DesignSystem"),
        .executableTarget(name: "RenderTokenCatalog", dependencies: ["DesignSystem"]),
        .testTarget(name: "DesignSystemTests", dependencies: ["DesignSystem"]),
    ]
)
