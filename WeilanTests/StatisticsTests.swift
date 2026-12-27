import XCTest
import Foundation
@testable import Weilan

final class StatisticsTests: XCTestCase {
    func testStatisticsCountsEachAttackAndDeduplicatesTags() {
        let firstStart = Date(timeIntervalSince1970: 1_700_000_000)
        let first = Attack(startedAt: firstStart, endedAt: firstStart.addingTimeInterval(90 * 60))
        first.entries.append(AttackEntry(recordedAt: firstStart, painLevel: 3, symptoms: ["畏光"], triggers: ["熬夜"]))
        first.entries.append(AttackEntry(recordedAt: firstStart.addingTimeInterval(20 * 60), painLevel: 5, symptoms: ["畏光"]))

        let secondStart = firstStart.addingTimeInterval(2 * 24 * 60 * 60)
        let second = Attack(startedAt: secondStart, endedAt: secondStart.addingTimeInterval(30 * 60))
        second.entries.append(AttackEntry(recordedAt: secondStart, painLevel: 1))

        let stats = StatisticsCalculator.calculate(
            attacks: [first, second],
            from: firstStart.addingTimeInterval(-1),
            to: secondStart.addingTimeInterval(60)
        )

        XCTAssertEqual(stats.count, 2)
        XCTAssertEqual(stats.averageDuration ?? 0, 60 * 60, accuracy: 0.001)
        XCTAssertEqual(stats.averagePeakPain ?? 0, 3, accuracy: 0.001)
        XCTAssertEqual(stats.tagCounts.first(where: { $0.name == "畏光" })?.count, 1)
    }

    func testActiveAttackHasNoDuration() {
        let attack = Attack(startedAt: .now)
        XCTAssertNil(attack.duration)
        XCTAssertTrue(attack.isActive)
    }
}

