import Foundation

struct AttackStatistics {
    let count: Int
    let averageDuration: TimeInterval?
    let averagePeakPain: Double?
    let tagCounts: [TagCount]
}

struct TagCount: Identifiable {
    let name: String
    let count: Int
    var id: String { name }
}

enum StatisticsCalculator {
    static func calculate(attacks: [Attack], from startDate: Date, to endDate: Date = .now) -> AttackStatistics {
        let inRange = attacks.filter { $0.startedAt >= startDate && $0.startedAt <= endDate }
        let completed = inRange.compactMap(\.duration)
        let pains = inRange.map(\.peakPain).filter { $0 > 0 }

        var counts: [String: Int] = [:]
        for attack in inRange {
            let labels = Set(attack.entries.flatMap { $0.symptoms + $0.medicines + $0.triggers })
            for label in labels { counts[label, default: 0] += 1 }
        }

        return AttackStatistics(
            count: inRange.count,
            averageDuration: completed.isEmpty ? nil : completed.reduce(0, +) / Double(completed.count),
            averagePeakPain: pains.isEmpty ? nil : Double(pains.reduce(0, +)) / Double(pains.count),
            tagCounts: counts.sorted { $0.value > $1.value }.map { TagCount(name: $0.key, count: $0.value) }
        )
    }
}

