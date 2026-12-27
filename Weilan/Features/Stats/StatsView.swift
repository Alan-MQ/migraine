import SwiftUI
import SwiftData
import Charts

struct StatsView: View {
    @Query(sort: \Attack.startedAt, order: .reverse) private var attacks: [Attack]
    @State private var range: RangeOption = .month

    enum RangeOption: String, CaseIterable, Identifiable {
        case month = "近 30 天"
        case quarter = "近 3 个月"
        var id: String { rawValue }

        func startDate(calendar: Calendar = .current, now: Date = .now) -> Date {
            switch self {
            case .month:
                return calendar.date(byAdding: .day, value: -29, to: calendar.startOfDay(for: now)) ?? now
            case .quarter:
                let components = calendar.dateComponents([.year, .month], from: now)
                let firstOfMonth = calendar.date(from: components) ?? now
                return calendar.date(byAdding: .month, value: -2, to: firstOfMonth) ?? now
            }
        }
    }

    private var statistics: AttackStatistics {
        StatisticsCalculator.calculate(attacks: attacks, from: range.startDate())
    }

    private var dailyCounts: [DayCount] {
        let calendar = Calendar.current
        let start = range.startDate()
        let days = max(1, calendar.dateComponents([.day], from: start, to: .now).day ?? 1)
        return (0...days).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            let next = calendar.date(byAdding: .day, value: 1, to: date) ?? date
            let count = attacks.filter { $0.startedAt >= date && $0.startedAt < next }.count
            return DayCount(date: date, count: count)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Picker("统计范围", selection: $range) {
                        ForEach(RangeOption.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)

                    kpis
                    chart
                    tagSection
                    emptyHint
                }
                .padding(20)
            }
            .background(WeilanStyle.background.ignoresSafeArea())
            .navigationTitle("统计")
        }
    }

    private var chart: some View {
        WeilanCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("每日发作")
                    .font(.headline)
                if dailyCounts.allSatisfy({ $0.count == 0 }) {
                    Text("这个时间段还没有记录。")
                        .font(.subheadline)
                        .foregroundStyle(WeilanStyle.muted)
                        .frame(maxWidth: .infinity, minHeight: 110)
                } else {
                    Chart(dailyCounts) { item in
                        BarMark(
                            x: .value("日期", item.date, unit: .day),
                            y: .value("发作次数", item.count)
                        )
                        .foregroundStyle(WeilanStyle.primary.gradient)
                        .cornerRadius(4)
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading, values: .automatic)
                    }
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .day, count: range == .month ? 5 : 14)) {
                            AxisGridLine()
                            AxisValueLabel(format: .dateTime.month(.defaultDigits).day(.defaultDigits))
                        }
                    }
                    .frame(height: 150)
                }
            }
        }
    }

    private var kpis: some View {
        HStack(spacing: 10) {
            KPI(title: "发作次数", value: "\(statistics.count)", tint: WeilanStyle.primary)
            KPI(title: "平均时长", value: statistics.averageDuration.map { DateFormatting.duration($0) } ?? "—", tint: WeilanStyle.secondary)
            KPI(title: "平均峰值", value: statistics.averagePeakPain.map { String(format: "%.1f", $0) } ?? "—", tint: WeilanStyle.warning)
        }
    }

    private var tagSection: some View {
        WeilanCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("出现过的标签")
                    .font(.headline)
                if statistics.tagCounts.isEmpty {
                    Text("还没有可用于统计的症状、药物或诱因。")
                        .font(.subheadline)
                        .foregroundStyle(WeilanStyle.muted)
                } else {
                    ForEach(statistics.tagCounts.prefix(8)) { item in
                        HStack {
                            Text(item.name)
                            Spacer()
                            Text("\(item.count) 次")
                                .foregroundStyle(WeilanStyle.muted)
                        }
                        .font(.subheadline)
                    }
                }
            }
        }
    }

    private var emptyHint: some View {
        Text("统计范围：\(DateFormatting.monthDay.string(from: range.startDate())) 至今。")
            .font(.caption)
            .foregroundStyle(WeilanStyle.muted)
            .frame(maxWidth: .infinity, alignment: .center)
    }
}

private struct DayCount: Identifiable {
    let date: Date
    let count: Int
    var id: Date { date }
}

private struct KPI: View {
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(WeilanStyle.muted)
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(WeilanStyle.card, in: RoundedRectangle(cornerRadius: 16))
    }
}

