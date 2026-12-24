// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Foundation

/// The configuration the app was built in.
enum BuildConfiguration: Sendable {
    case debug
    case release

    /// The configuration of this build.
    static var current: BuildConfiguration {
        #if DEBUG
        .debug
        #else
        .release
        #endif
    }
}

/// How the app starts. A Debug build reads it from its launch arguments, so every designed
/// state can be opened in the simulator. A Release build ignores the arguments and always
/// starts the standard way.
///
/// The arguments:
/// - `-startPage more|day|habits`: the page the app opens on.
/// - `-now <ISO 8601>`: a fixed current moment, such as `2026-12-23T09:41:00Z`, or a date
///   alone, such as `2026-12-23`, which fixes that date in the device's time zone.
/// - `-seed empty|demo`: a database in memory, empty or filled with synthetic habits, in
///   place of the database on the device.
/// - `-sheet settings|howToUse|about`: the settings sheet, open at launch. Each of the three
///   values opens the settings sheet.
///
/// An argument with a value it does not know is ignored.
struct LaunchOptions: Equatable, Sendable {
    /// The database to start from in place of the one on the device.
    enum Seed: String, Sendable {
        case empty
        case demo
    }

    /// A sheet that is open at launch.
    enum Sheet: String, Sendable {
        case settings
        case howToUse
        case about
    }

    var startPage: Page = .start
    var now: Date?
    var seed: Seed?
    var sheet: Sheet?

    /// The standard start: Day, the device's clock and database, no sheet.
    static let standard = LaunchOptions()

    init() {}

    init(arguments: [String], configuration: BuildConfiguration) {
        guard configuration == .debug else { return }
        let values = Self.values(in: arguments)
        startPage = values["-startPage"].flatMap(Page.init(rawValue:)) ?? .start
        now = values["-now"].flatMap(Self.moment)
        seed = values["-seed"].flatMap(Seed.init(rawValue:))
        sheet = values["-sheet"].flatMap(Sheet.init(rawValue:))
    }

    /// The options of this launch.
    static var current: LaunchOptions {
        LaunchOptions(arguments: ProcessInfo.processInfo.arguments, configuration: .current)
    }

    /// Each argument that starts with `-`, with the argument after it as its value.
    private static func values(in arguments: [String]) -> [String: String] {
        var values: [String: String] = [:]
        for (name, value) in zip(arguments, arguments.dropFirst()) where name.hasPrefix("-") {
            values[name] = value
        }
        return values
    }

    /// A moment in ISO 8601: a date and a time with a time zone, or a date alone.
    ///
    /// A date alone is read as noon of that date in the device's time zone, which is the zone
    /// the app takes the current day in. Noon is later than the latest hour a new day can
    /// start, so the fixed day is that date for every day boundary.
    private static func moment(_ text: String) -> Date? {
        if let moment = try? Date(text, strategy: .iso8601) {
            return moment
        }
        guard let date = try? Date(text, strategy: .iso8601.year().month().day()) else {
            return nil
        }
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        var components = utc.dateComponents([.year, .month, .day], from: date)
        components.hour = 12
        var local = Calendar(identifier: .gregorian)
        local.timeZone = .current
        return local.date(from: components)
    }
}
