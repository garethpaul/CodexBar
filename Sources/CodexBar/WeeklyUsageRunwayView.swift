import CodexBarCore
import SwiftUI

struct WeeklyUsageRunwayView: View {
    let runway: WeeklyUsageRunway
    let forecast: String?
    @Environment(\.menuItemHighlighted) private var isHighlighted

    private var status: String {
        if self.runway.deltaPercent > 2 {
            let days = self.runway.borrowedDays
            if days < 1 {
                return "Borrowed \(Int((days * 100).rounded()))% of a day"
            }
            return String(format: "Borrowed %.1f days", days)
        }
        if self.runway.deltaPercent < -2 {
            return "\(Int(abs(self.runway.deltaPercent).rounded()))% in reserve"
        }
        return "On pace"
    }

    private var statusColor: Color {
        if self.isHighlighted { return MenuHighlightStyle.primary(true) }
        if self.runway.deltaPercent > 2 { return .orange }
        if self.runway.deltaPercent < -2 { return .green }
        return MenuHighlightStyle.primary(false)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(self.statusColor)
                        .frame(width: 6, height: 6)
                        .accessibilityHidden(true)
                    Text(self.status)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(MenuHighlightStyle.primary(self.isHighlighted))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if let forecast = self.forecast {
                    Text(forecast)
                        .font(.caption2)
                        .foregroundStyle(MenuHighlightStyle.secondary(self.isHighlighted))
                        .lineLimit(1)
                }
            }

            HStack(spacing: 3) {
                ForEach(self.runway.days) { day in
                    self.dayTile(day)
                }
            }
        }
        .help("Seven 24-hour budgets, as percentages of the weekly quota. Usage is assigned to the earliest first.")
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Weekly daily budget")
    }

    private func dayTile(_ day: WeeklyUsageRunway.Day) -> some View {
        let label = day.remainingPercent < 0.05
            ? "Used"
            : String(format: "%.1f%%", day.remainingPercent)
        return VStack(spacing: 3) {
            Text(day.endsAt, format: .dateTime.weekday(.abbreviated))
                .font(.caption2)
                .fontWeight(day.isCurrent ? .semibold : .regular)
                .foregroundStyle(day.isCurrent
                    ? MenuHighlightStyle.primary(self.isHighlighted)
                    : MenuHighlightStyle.secondary(self.isHighlighted))
                .lineLimit(1)
            GeometryReader { proxy in
                let borrowed = self.runway.deltaPercent > 2 ? day.borrowedPercent : 0
                let regular = day.usedPercent - borrowed
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(MenuHighlightStyle.progressTrack(self.isHighlighted))
                    HStack(spacing: 0) {
                        Rectangle()
                            .fill(MenuHighlightStyle.primary(self.isHighlighted).opacity(0.18))
                            .frame(width: proxy.size.width * regular / day.allocationPercent)
                        Rectangle()
                            .fill(self.isHighlighted ? Color.white.opacity(0.35) : Color.orange.opacity(0.4))
                            .frame(width: proxy.size.width * borrowed / day.allocationPercent)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                }
            }
            .frame(height: 23)
            .overlay {
                Text(label)
                    .font(.caption2.monospacedDigit().weight(.medium))
                    .foregroundStyle(MenuHighlightStyle.primary(self.isHighlighted))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(day.endsAt, format: .dateTime.weekday(.wide).hour().minute()))
        .accessibilityValue(String(
            format: "%.1f percent of weekly quota left; %.1f borrowed",
            day.remainingPercent,
            day.borrowedPercent))
    }
}
