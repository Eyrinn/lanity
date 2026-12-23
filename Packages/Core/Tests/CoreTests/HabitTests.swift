// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import Testing

let weekdaysOnly: Set<Weekday> = [.monday, .tuesday, .wednesday, .thursday, .friday]

@Suite struct HabitGoalsTests {
    @Test func theQuotaDefaultsToTheNumberOfWeekdays() throws {
        #expect(try HabitGoals(dailyGoal: 1).weeklyQuota == 7)
        #expect(try HabitGoals(dailyGoal: 1, weekdays: weekdaysOnly).weeklyQuota == 5)
    }

    @Test func theQuotaStaysWithinOneAndTheNumberOfWeekdays() throws {
        #expect(try HabitGoals(dailyGoal: 1, weekdays: weekdaysOnly, weeklyQuota: 9).weeklyQuota == 5)
        #expect(try HabitGoals(dailyGoal: 1, weeklyQuota: 0).weeklyQuota == 1)
        #expect(try HabitGoals(dailyGoal: 1, weeklyQuota: 4).weeklyQuota == 4)
    }

    @Test func theQuotaDropsWhenFewerWeekdaysAreSelected() throws {
        let goals = try HabitGoals(dailyGoal: 1, weeklyQuota: 6)
        #expect(try goals.selecting(weekdaysOnly).weeklyQuota == 5)
        let lower = try HabitGoals(dailyGoal: 1, weeklyQuota: 3)
        #expect(try lower.selecting(weekdaysOnly).weeklyQuota == 3)
    }

    @Test func goalsBelowOneAndNoWeekdaysAreRefused() {
        #expect(throws: HabitGoalsError.dailyGoalBelowOne) { try HabitGoals(dailyGoal: 0) }
        #expect(throws: HabitGoalsError.stepBelowOne) { try HabitGoals(dailyGoal: 1, step: 0) }
        #expect(throws: HabitGoalsError.noWeekdays) { try HabitGoals(dailyGoal: 1, weekdays: []) }
        #expect(throws: HabitGoalsError.monthlyGoalBelowOne) {
            try HabitGoals(dailyGoal: 1, monthlyGoal: 0)
        }
    }

    @Test func weekdaysOnlyIsNotScheduledAtTheWeekend() throws {
        let goals = try HabitGoals(dailyGoal: 1, weekdays: weekdaysOnly)
        #expect(goals.isScheduled(on: Day(year: 2026, month: 12, day: 25)))
        #expect(!goals.isScheduled(on: Day(year: 2026, month: 12, day: 26)))
        #expect(!goals.isScheduled(on: Day(year: 2026, month: 12, day: 27)))
    }
}

@Suite struct MonthlyGoalTests {
    let january = Month(year: 2027, month: 1)

    @Test func sixOfSevenInAThirtyOneDayMonthSuggestsTwentySix() throws {
        let goals = try HabitGoals(dailyGoal: 1, weeklyQuota: 6)
        #expect(goals.suggestedMonthlyGoal(in: january) == 26)
    }

    @Test func fiveOfSevenInAThirtyOneDayMonthSuggestsTwentyTwo() throws {
        let goals = try HabitGoals(dailyGoal: 1, weeklyQuota: 5)
        #expect(goals.suggestedMonthlyGoal(in: january) == 22)
    }

    @Test func fourOfFiveWeekdaysWithTwentyThreeWeekdaysSuggestsEighteen() throws {
        // March 2027 has 23 days from Monday to Friday.
        let march = Month(year: 2027, month: 3)
        let goals = try HabitGoals(dailyGoal: 1, weekdays: weekdaysOnly, weeklyQuota: 4)
        #expect(goals.scheduledDayCount(in: march) == 23)
        #expect(goals.suggestedMonthlyGoal(in: march) == 18)
    }

    @Test func theSuggestionIsAtLeastOne() throws {
        let goals = try HabitGoals(dailyGoal: 1, weekdays: [.monday], weeklyQuota: 1)
        #expect(goals.suggestedMonthlyGoal(in: Month(year: 2027, month: 2)) == 4)
        #expect(goals.suggestedMonthlyGoal(in: Month(year: 2027, month: 2)) >= 1)
    }

    @Test func aSetGoalIsCappedAtTheMonthsScheduledDays() throws {
        let goals = try HabitGoals(dailyGoal: 1, monthlyGoal: 30)
        let february = Month(year: 2027, month: 2)
        #expect(goals.scheduledDayCount(in: february) == 28)
        #expect(goals.monthlyGoal(in: february) == 28)
        #expect(goals.monthlyGoal(in: january) == 30)
    }

    @Test func noSetGoalUsesTheSuggestion() throws {
        let goals = try HabitGoals(dailyGoal: 1, weeklyQuota: 6)
        #expect(goals.monthlyGoal(in: january) == 26)
    }
}

@Suite struct ReminderTests {
    @Test func aTimeIsAMinuteOfTheDay() throws {
        let time = try #require(ReminderTime(hour: 7, minute: 30))
        #expect(time.minuteOfDay == 450)
        #expect(time.hour == 7 && time.minute == 30)
        #expect(ReminderTime(minuteOfDay: 1439) != nil)
        #expect(ReminderTime(minuteOfDay: 1440) == nil)
        #expect(ReminderTime(minuteOfDay: -1) == nil)
        #expect(ReminderTime(hour: 24, minute: 0) == nil)
    }

    @Test func aDraftKeepsItsTimesInOrder() throws {
        let times = [480, 420, 1200].compactMap { ReminderTime(minuteOfDay: $0) }
        let draft = try HabitDraft(name: "Water", emoji: "💧", unit: "glasses",
                                   goals: HabitGoals(dailyGoal: 8), reminders: times)
        #expect(draft.reminders.map(\.minuteOfDay) == [420, 480, 1200])
    }

    @Test func aDraftRefusesARepeatedTime() throws {
        let goals = try HabitGoals(dailyGoal: 8)
        let times = [480, 420, 480].compactMap { ReminderTime(minuteOfDay: $0) }
        #expect(throws: HabitDraftError.repeatedReminder(ReminderTime(minuteOfDay: 480)!)) {
            try HabitDraft(name: "Water", emoji: "💧", unit: "glasses", goals: goals,
                           reminders: times)
        }
    }

    @Test func aDraftRefusesMoreThanTenTimes() throws {
        let goals = try HabitGoals(dailyGoal: 1)
        let ten = (0..<10).compactMap { ReminderTime(minuteOfDay: $0 * 60) }
        #expect(try HabitDraft(name: "Read", emoji: "📖", unit: "pages", goals: goals,
                               reminders: ten).reminders.count == 10)
        let eleven = (0..<11).compactMap { ReminderTime(minuteOfDay: $0 * 60) }
        #expect(throws: HabitDraftError.tooManyReminders(11)) {
            try HabitDraft(name: "Read", emoji: "📖", unit: "pages", goals: goals,
                           reminders: eleven)
        }
    }
}
