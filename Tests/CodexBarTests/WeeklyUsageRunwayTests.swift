import CodexBarCore
import Foundation
import Testing

@Suite
struct WeeklyUsageRunwayTests {
    private let day: TimeInterval = 24 * 60 * 60
    private let now = Date(timeIntervalSince1970: 0)

    @Test
    func borrowsFromNextDayAfterOneDay() throws {
        let runway = try #require(WeeklyUsageRunway.make(window: self.window(used: 22, daysLeft: 6), now: self.now))
        #expect(runway.days.count == 7)
        #expect(abs(runway.borrowedDays - 0.54) < 0.001)
        #expect(abs(runway.days[0].remainingPercent) < 0.001)
        #expect(abs(runway.days[1].remainingPercent - 6.5714) < 0.001)
        #expect(abs(runway.days[1].borrowedPercent - 7.7143) < 0.001)
        #expect(runway.days[1].isCurrent)
        #expect(abs(runway.days.map(\.remainingPercent).reduce(0, +) - 78) < 0.001)
        #expect(runway.days.last?.endsAt == self.now.addingTimeInterval(6 * self.day))
    }

    @Test
    func marksOnlyUsageAheadOfLinearPaceAsBorrowed() throws {
        let runway = try #require(WeeklyUsageRunway.make(window: self.window(used: 13, daysLeft: 6.5), now: self.now))
        #expect(runway.days[0].isCurrent)
        #expect(abs(runway.days[0].borrowedPercent - (13 - 100.0 / 14)) < 0.001)
        #expect(runway.days[1].borrowedPercent == 0)
    }

    @Test
    func keepsUnusedPriorBudgetAsReserve() throws {
        let runway = try #require(WeeklyUsageRunway.make(window: self.window(used: 5, daysLeft: 4), now: self.now))
        #expect(runway.deltaPercent < 0)
        #expect(runway.borrowedDays == 0)
        #expect(runway.days.allSatisfy { $0.borrowedPercent == 0 })
        #expect(abs(runway.days.map(\.remainingPercent).reduce(0, +) - 95) < 0.001)
    }

    @Test
    func handlesEmptyAndExhaustedQuota() throws {
        let empty = try #require(WeeklyUsageRunway.make(window: self.window(used: 0, daysLeft: 7), now: self.now))
        let full = try #require(WeeklyUsageRunway.make(window: self.window(used: 100, daysLeft: 2), now: self.now))
        #expect(empty.borrowedDays == 0)
        #expect(empty.days.allSatisfy { $0.usedPercent == 0 })
        #expect(full.days.allSatisfy { $0.remainingPercent < 0.001 })
    }

    @Test
    func rejectsInvalidOrNonweeklyWindows() {
        let invalid = [
            self.window(used: 22, daysLeft: 0),
            self.window(used: 22, daysLeft: 8),
            self.window(used: 22, daysLeft: 7),
            self.window(used: .nan, daysLeft: 6),
            RateWindow(usedPercent: 22, windowMinutes: 300, resetsAt: self.now.addingTimeInterval(60), resetDescription: nil),
            RateWindow(usedPercent: 22, windowMinutes: 10080, resetsAt: nil, resetDescription: nil),
        ]
        #expect(invalid.allSatisfy { WeeklyUsageRunway.make(window: $0, now: self.now) == nil })
    }

    private func window(used: Double, daysLeft: Double) -> RateWindow {
        RateWindow(
            usedPercent: used,
            windowMinutes: 10080,
            resetsAt: self.now.addingTimeInterval(daysLeft * self.day),
            resetDescription: nil)
    }
}
