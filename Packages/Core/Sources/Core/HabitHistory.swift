// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

/// Why a write to a habit's values is refused.
public enum HabitWriteError: Error, Hashable, Sendable {
    /// No habit has this id.
    case habitNotFound
    /// The day is before the habit's first rule, so no goals apply to it.
    case beforeCreation(Day)
    /// The write would take the day's stored value outside 0 to the daily goal.
    case outsideGoal(value: Int, dailyGoal: Int)
    /// A backfill names a day the habit was not scheduled on.
    case notScheduled(Day)
    /// A backfill names a day that is not before today.
    case notInPast(Day)
    /// A new order does not name every active habit exactly once.
    case orderMismatch
}

/// The rules and entries of one habit, and every fact about its days that follows from
/// them. All of it is computed: nothing here reads a clock, a calendar or storage.
public struct HabitHistory: Hashable, Sendable {
    /// The rule versions, oldest effective day first, at most one per day.
    public let rules: [HabitRule]
    public let entries: [Entry]

    /// When two rules have the same effective day, the later one in `rules` is kept.
    public init(rules: [HabitRule], entries: [Entry]) {
        var byDay: [Day: HabitRule] = [:]
        for rule in rules { byDay[rule.effectiveDay] = rule }
        self.rules = byDay.values.sorted { $0.effectiveDay < $1.effectiveDay }
        self.entries = entries
    }

    /// The day the habit's first rule takes effect: the first day it has goals.
    public var firstDay: Day? { rules.first?.effectiveDay }

    /// The rule in force on `day`: the one with the latest effective day on or before it.
    /// Nil before the first rule.
    public func rule(on day: Day) -> HabitRule? {
        rules.last { $0.effectiveDay <= day }
    }

    /// Whether the rule in force on `day` schedules the habit on it.
    public func isScheduled(on day: Day) -> Bool {
        rule(on: day)?.goals.isScheduled(on: day) ?? false
    }

    /// The sum of the deltas of the entries that count for `day`.
    public func storedValue(on day: Day) -> Int {
        entries.reduce(0) { $1.day == day ? $0 + $1.delta : $0 }
    }

    /// The day's value: its stored value kept within 0 and the daily goal in force that
    /// day. The upper limit matters only when the goal was lowered after the day's
    /// entries were written. Before the first rule the value is 0.
    public func value(on day: Day) -> Int {
        guard let goal = rule(on: day)?.goals.dailyGoal else { return 0 }
        return min(max(storedValue(on: day), 0), goal)
    }

    /// Whether `day` is done: the habit was scheduled on it by the rule in force that day,
    /// and the day's value reached that rule's daily goal.
    public func isDone(_ day: Day) -> Bool {
        guard let goals = rule(on: day)?.goals, goals.isScheduled(on: day) else { return false }
        return value(on: day) >= goals.dailyGoal
    }

    /// The number of done days among `days`.
    public func doneDayCount<Days: Sequence<Day>>(in days: Days) -> Int {
        days.reduce(0) { isDone($1) ? $0 + 1 : $0 }
    }

    /// The done days of the week that contains `day`, against the weekly quota in force on
    /// `today`. Nil when no rule is in force on `today`.
    public func weekProgress(containing day: Day, today: Day,
                             settings: CalendarSettings) -> HabitProgress? {
        guard let goals = rule(on: today)?.goals else { return nil }
        return HabitProgress(done: doneDayCount(in: settings.week(of: day)),
                             target: goals.weeklyQuota)
    }

    /// The done days of `month`, against the monthly goal that the rule in force on
    /// `today` gives for that month. Nil when no rule is in force on `today`.
    public func monthProgress(_ month: Month, today: Day) -> HabitProgress? {
        guard let goals = rule(on: today)?.goals else { return nil }
        return HabitProgress(done: doneDayCount(in: month.days),
                             target: goals.monthlyGoal(in: month))
    }

    // MARK: Writes

    /// The delta a tap writes on `day`: the step in force that day. Refused when it would
    /// take the stored value above the daily goal.
    public func stepDelta(on day: Day) throws(HabitWriteError) -> Int {
        let goals = try goals(on: day)
        try check(storedValue(on: day) + goals.step, against: goals)
        return goals.step
    }

    /// The delta a correction writes to set `day`'s value to `value`. Refused when `value`
    /// is outside 0 to the daily goal in force that day.
    public func correctionDelta(on day: Day, to value: Int) throws(HabitWriteError) -> Int {
        try check(value, against: goals(on: day))
        return value - storedValue(on: day)
    }

    /// The delta a backfill writes to set a past day's value to `value`. Refused unless
    /// `day` is before `today`, on or after the first rule, and scheduled by the rule in
    /// force that day, and unless `value` is within 0 to that day's daily goal.
    public func backfillDelta(on day: Day, to value: Int,
                              today: Day) throws(HabitWriteError) -> Int {
        guard day < today else { throw .notInPast(day) }
        let goals = try goals(on: day)
        guard goals.isScheduled(on: day) else { throw .notScheduled(day) }
        try check(value, against: goals)
        return value - storedValue(on: day)
    }

    private func goals(on day: Day) throws(HabitWriteError) -> HabitGoals {
        guard let goals = rule(on: day)?.goals else { throw .beforeCreation(day) }
        return goals
    }

    private func check(_ value: Int, against goals: HabitGoals) throws(HabitWriteError) {
        guard (0...goals.dailyGoal).contains(value) else {
            throw .outsideGoal(value: value, dailyGoal: goals.dailyGoal)
        }
    }
}

/// Done days against a target, such as "3 of 6".
public struct HabitProgress: Hashable, Sendable {
    public let done: Int
    public let target: Int

    public init(done: Int, target: Int) {
        self.done = done
        self.target = target
    }

    public var isReached: Bool { done >= target }
}
