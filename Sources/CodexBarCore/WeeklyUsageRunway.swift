import Foundation

/// A weekly quota allocated chronologically into seven equal 24-hour budgets.
/// This represents planned capacity, not measured historical usage by day.
public struct WeeklyUsageRunway: Sendable {
    public struct Day: Identifiable, Sendable {
        public let id: Int
        public let endsAt: Date
        public let allocationPercent: Double
        public let usedPercent: Double
        public let borrowedPercent: Double
        public let isCurrent: Bool

        public var remainingPercent: Double {
            max(0, self.allocationPercent - self.usedPercent)
        }
    }

    public let days: [Day]
    public let deltaPercent: Double
    public let dailyAllocationPercent: Double

    public var borrowedDays: Double {
        max(0, self.deltaPercent / self.dailyAllocationPercent)
    }

    public static func make(window: RateWindow, now: Date = .init()) -> WeeklyUsageRunway? {
        let dayCount = 7
        let daySeconds: TimeInterval = 24 * 60 * 60
        guard window.windowMinutes == nil || window.windowMinutes == dayCount * 24 * 60,
              let resetsAt = window.resetsAt,
              resetsAt.timeIntervalSince(now).isFinite,
              window.usedPercent.isFinite,
              let pace = UsagePace.weekly(window: window, now: now)
        else {
            return nil
        }

        let allocation = 100.0 / Double(dayCount)
        let start = resetsAt.addingTimeInterval(-Double(dayCount) * daySeconds)
        let days = (0..<dayCount).map { index in
            let dayStart = start.addingTimeInterval(Double(index) * daySeconds)
            let dayEnd = dayStart.addingTimeInterval(daySeconds)
            let allocatedBefore = Double(index) * allocation
            let used = min(allocation, max(0, pace.actualUsedPercent - allocatedBefore))
            let planned = min(allocation, max(0, pace.expectedUsedPercent - allocatedBefore))
            return Day(
                id: index,
                endsAt: dayEnd,
                allocationPercent: allocation,
                usedPercent: used,
                borrowedPercent: max(0, used - planned),
                isCurrent: dayStart <= now && now < dayEnd)
        }

        return WeeklyUsageRunway(
            days: days,
            deltaPercent: pace.deltaPercent,
            dailyAllocationPercent: allocation)
    }
}
