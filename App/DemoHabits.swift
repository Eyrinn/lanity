// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

#if DEBUG
import Core
import Foundation

/// Invented habits with two weeks of history, for `-seed demo` in a Debug build. None of it
/// is anybody's real data.
enum DemoHabits {
    private struct Sample {
        let name: String
        let emoji: String
        let unit: String
        let dailyGoal: Int
        let weekdays: Set<Weekday>
        /// The value of each past day, from the oldest; the pattern repeats.
        let pastValues: [Int]
        /// The number of taps already recorded today.
        let tapsToday: Int
    }

    private static let samples = [
        Sample(name: "Drink water", emoji: "💧", unit: "glasses", dailyGoal: 8,
               weekdays: Set(Weekday.allCases), pastValues: [8, 6, 8, 8, 3, 8, 7], tapsToday: 3),
        Sample(name: "Read", emoji: "📖", unit: "pages", dailyGoal: 1,
               weekdays: Set(Weekday.allCases), pastValues: [1, 1, 0, 1], tapsToday: 1),
        Sample(name: "Stretch", emoji: "🤸", unit: "times", dailyGoal: 2,
               weekdays: [.monday, .wednesday, .friday], pastValues: [2, 1, 2], tapsToday: 0),
        Sample(name: "Walk", emoji: "🚶", unit: "times", dailyGoal: 1,
               weekdays: [.tuesday, .thursday, .saturday, .sunday], pastValues: [1, 0], tapsToday: 0),
    ]

    /// The number of past days each habit has a history for.
    static let historyDays = 14

    /// Adds the habits to `store`, created at `moment`. The goals of each habit take effect
    /// `historyDays` days before `today`, and each habit gets a value on each past scheduled
    /// day and today's taps.
    static func add(to store: any HabitStoring, today: Day, at moment: Date) async throws {
        let firstDay = today.adding(days: -historyDays)
        for sample in samples {
            let goals = try HabitGoals(dailyGoal: sample.dailyGoal, weekdays: sample.weekdays)
            let draft = try HabitDraft(name: sample.name, emoji: sample.emoji, unit: sample.unit,
                                       goals: goals)
            let id = try await store.createHabit(draft, on: firstDay, at: moment)
            for offset in 0..<historyDays {
                let day = firstDay.adding(days: offset)
                guard goals.isScheduled(on: day) else { continue }
                let value = sample.pastValues[offset % sample.pastValues.count]
                try await store.correctDay(day, for: id, to: value, at: moment)
            }
            for _ in 0..<sample.tapsToday {
                try await store.recordStep(for: id, on: today, at: moment)
            }
        }
    }
}
#endif
