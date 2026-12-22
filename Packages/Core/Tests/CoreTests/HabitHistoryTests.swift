// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import Testing

/// Monday 2026-12-21 and the days around it.
let monday = Day(year: 2026, month: 12, day: 21)
let sundayBefore = monday.adding(days: -1)

func entry(_ day: Day, _ delta: Int, _ kind: Entry.Kind = .tap) -> Entry {
    Entry(id: UUID(), day: day, delta: delta, recordedAt: moment(2026, 12, 1, 12), kind: kind)
}

func rule(_ day: Day, _ goals: HabitGoals) -> HabitRule {
    HabitRule(effectiveDay: day, goals: goals)
}

@Suite struct RuleInForceTests {
    @Test func aRuleAppliesUntilTheNextOne() throws {
        let first = try HabitGoals(dailyGoal: 2)
        let second = try HabitGoals(dailyGoal: 3)
        let history = HabitHistory(rules: [rule(monday.adding(days: 3), second), rule(monday, first)],
                                   entries: [])
        #expect(history.firstDay == monday)
        #expect(history.rule(on: monday.adding(days: -1)) == nil)
        #expect(history.rule(on: monday)?.goals == first)
        #expect(history.rule(on: monday.adding(days: 2))?.goals == first)
        #expect(history.rule(on: monday.adding(days: 3))?.goals == second)
        #expect(history.rule(on: monday.adding(days: 30))?.goals == second)
    }

    @Test func aLaterRuleOnTheSameDayReplacesTheEarlierOne() throws {
        let morning = try HabitGoals(dailyGoal: 2)
        let evening = try HabitGoals(dailyGoal: 4)
        let history = HabitHistory(rules: [rule(monday, morning), rule(monday, evening)], entries: [])
        #expect(history.rules.count == 1)
        #expect(history.rule(on: monday)?.goals == evening)
    }

    @Test func aDayIsScheduledByTheRuleInForceThatDay() throws {
        let everyDay = try HabitGoals(dailyGoal: 1)
        let workdays = try HabitGoals(dailyGoal: 1, weekdays: weekdaysOnly)
        let saturday = monday.adding(days: 5)
        let history = HabitHistory(rules: [rule(monday, everyDay), rule(monday.adding(days: 7), workdays)],
                                   entries: [])
        #expect(history.isScheduled(on: saturday))
        #expect(!history.isScheduled(on: saturday.adding(days: 7)))
        #expect(!history.isScheduled(on: sundayBefore))
    }
}

@Suite struct DayValueTests {
    @Test func theValueIsTheSumOfTheDaysEntries() throws {
        let history = HabitHistory(rules: [rule(monday, try HabitGoals(dailyGoal: 5))],
                                   entries: [entry(monday, 2), entry(monday, 2),
                                             entry(monday, -1, .correction), entry(monday.adding(days: 1), 4)])
        #expect(history.storedValue(on: monday) == 3)
        #expect(history.value(on: monday) == 3)
        #expect(history.value(on: monday.adding(days: 1)) == 4)
    }

    @Test func aGoalLoweredOnTheSameDayClampsTheValue() throws {
        let history = HabitHistory(rules: [rule(monday, try HabitGoals(dailyGoal: 2))],
                                   entries: [entry(monday, 1), entry(monday, 1), entry(monday, 1)])
        #expect(history.storedValue(on: monday) == 3)
        #expect(history.value(on: monday) == 2)
    }

    @Test func raisingTheGoalLeavesYesterdayDone() throws {
        let today = monday.adding(days: 1)
        let history = HabitHistory(rules: [rule(monday, try HabitGoals(dailyGoal: 2)),
                                           rule(today, try HabitGoals(dailyGoal: 3))],
                                   entries: [entry(monday, 1), entry(monday, 1), entry(today, 2)])
        #expect(history.value(on: monday) == 2)
        #expect(history.rule(on: monday)?.goals.dailyGoal == 2)
        #expect(history.isDone(monday))
        #expect(history.value(on: today) == 2)
        #expect(!history.isDone(today))
    }

    @Test func aDayIsDoneOnlyWhenScheduled() throws {
        let saturday = monday.adding(days: 5)
        let history = HabitHistory(rules: [rule(monday, try HabitGoals(dailyGoal: 1, weekdays: weekdaysOnly))],
                                   entries: [entry(saturday, 1), entry(monday, 1)])
        #expect(history.value(on: saturday) == 1)
        #expect(!history.isDone(saturday))
        #expect(history.isDone(monday))
    }

    @Test func nothingCountsBeforeTheFirstRule() throws {
        let history = HabitHistory(rules: [rule(monday, try HabitGoals(dailyGoal: 1))],
                                   entries: [entry(sundayBefore, 1)])
        #expect(history.value(on: sundayBefore) == 0)
        #expect(!history.isDone(sundayBefore))
    }
}

@Suite struct ProgressTests {
    @Test func theWeekStartingMondayCountsOneDoneDay() throws {
        let start = monday.adding(days: -7)
        let history = HabitHistory(rules: [rule(start, try HabitGoals(dailyGoal: 1, weeklyQuota: 6))],
                                   entries: [entry(sundayBefore, 1), entry(monday, 1)])
        let settings = CalendarSettings(firstWeekday: .monday)
        let progress = history.weekProgress(containing: monday.adding(days: 2), today: monday.adding(days: 2),
                                            settings: settings)
        #expect(progress == HabitProgress(done: 1, target: 6))
        let previous = history.weekProgress(containing: sundayBefore, today: monday, settings: settings)
        #expect(previous?.done == 1)
    }

    @Test func aWeekStartingSundayCountsBothDays() throws {
        let start = monday.adding(days: -7)
        let history = HabitHistory(rules: [rule(start, try HabitGoals(dailyGoal: 1))],
                                   entries: [entry(sundayBefore, 1), entry(monday, 1)])
        let settings = CalendarSettings(firstWeekday: .sunday)
        #expect(history.weekProgress(containing: monday, today: monday, settings: settings)
                == HabitProgress(done: 2, target: 7))
    }

    @Test func theWeekUsesTheQuotaInForceToday() throws {
        let history = HabitHistory(rules: [rule(monday, try HabitGoals(dailyGoal: 1, weeklyQuota: 6)),
                                           rule(monday.adding(days: 2), try HabitGoals(dailyGoal: 1, weeklyQuota: 3))],
                                   entries: [])
        let settings = CalendarSettings(firstWeekday: .monday)
        #expect(history.weekProgress(containing: monday, today: monday.adding(days: 2),
                                     settings: settings)?.target == 3)
        #expect(history.weekProgress(containing: monday, today: sundayBefore, settings: settings) == nil)
    }

    @Test func theMonthCountsItsDoneDaysAgainstItsGoal() throws {
        let january = Month(year: 2027, month: 1)
        let first = january.firstDay
        let history = HabitHistory(rules: [rule(monday, try HabitGoals(dailyGoal: 1, weeklyQuota: 6))],
                                   entries: [entry(first, 1), entry(first.adding(days: 1), 1),
                                             entry(monday, 1)])
        #expect(history.monthProgress(january, today: first.adding(days: 1))
                == HabitProgress(done: 2, target: 26))
    }

    @Test func aDoneDayCountsOnlyWhenScheduledThatDay() throws {
        // Every day until Thursday, then weekdays only: Saturday no longer counts.
        let history = HabitHistory(rules: [rule(monday, try HabitGoals(dailyGoal: 1)),
                                           rule(monday.adding(days: 3), try HabitGoals(dailyGoal: 1, weekdays: weekdaysOnly))],
                                   entries: (0..<7).map { entry(monday.adding(days: $0), 1) })
        let settings = CalendarSettings(firstWeekday: .monday)
        #expect(history.weekProgress(containing: monday, today: monday.adding(days: 6),
                                     settings: settings)?.done == 5)
    }
}

@Suite struct WriteTests {
    let today = monday.adding(days: 2)

    func history(_ entries: [Entry] = []) throws -> HabitHistory {
        HabitHistory(rules: [rule(monday, try HabitGoals(dailyGoal: 3, step: 2, weekdays: weekdaysOnly))],
                     entries: entries)
    }

    @Test func aStepAddsTheStepInForce() throws {
        #expect(try history().stepDelta(on: today) == 2)
    }

    @Test func aStepAtTheGoalIsRefused() throws {
        let full = try history([entry(today, 3)])
        #expect(throws: HabitWriteError.outsideGoal(value: 5, dailyGoal: 3)) {
            try full.stepDelta(on: today)
        }
        let almost = try history([entry(today, 2)])
        #expect(throws: HabitWriteError.outsideGoal(value: 4, dailyGoal: 3)) {
            try almost.stepDelta(on: today)
        }
    }

    @Test func aCorrectionSetsTheValueWithinTheGoal() throws {
        let tapped = try history([entry(today, 2)])
        #expect(try tapped.correctionDelta(on: today, to: 1) == -1)
        #expect(try tapped.correctionDelta(on: today, to: 0) == -2)
        #expect(throws: HabitWriteError.outsideGoal(value: -1, dailyGoal: 3)) {
            try tapped.correctionDelta(on: today, to: -1)
        }
        #expect(throws: HabitWriteError.outsideGoal(value: 4, dailyGoal: 3)) {
            try tapped.correctionDelta(on: today, to: 4)
        }
    }

    @Test func writesBeforeTheFirstRuleAreRefused() throws {
        #expect(throws: HabitWriteError.beforeCreation(sundayBefore)) {
            try history().stepDelta(on: sundayBefore)
        }
    }

    @Test func aBackfillFillsAPastScheduledDay() throws {
        #expect(try history().backfillDelta(on: monday, to: 3, today: today) == 3)
        #expect(try history([entry(monday, 1)]).backfillDelta(on: monday, to: 3, today: today) == 2)
    }

    @Test func aBackfillIsRefusedOutsidePastScheduledDays() throws {
        let saturdayBefore = monday.adding(days: -2)
        let laterSaturday = monday.adding(days: 5)
        let weekLater = monday.adding(days: 10)
        #expect(throws: HabitWriteError.notInPast(today)) {
            try history().backfillDelta(on: today, to: 1, today: today)
        }
        #expect(throws: HabitWriteError.beforeCreation(saturdayBefore)) {
            try history().backfillDelta(on: saturdayBefore, to: 1, today: today)
        }
        #expect(throws: HabitWriteError.notScheduled(laterSaturday)) {
            try history().backfillDelta(on: laterSaturday, to: 1, today: weekLater)
        }
        #expect(throws: HabitWriteError.outsideGoal(value: 4, dailyGoal: 3)) {
            try history().backfillDelta(on: monday, to: 4, today: today)
        }
    }
}
