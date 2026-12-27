import Foundation
import SwiftData

@Model
final class Attack {
    var id: UUID
    var startedAt: Date
    var endedAt: Date?

    @Relationship(deleteRule: .cascade, inverse: \AttackEntry.attack)
    var entries: [AttackEntry]

    init(startedAt: Date = .now, endedAt: Date? = nil) {
        self.id = UUID()
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.entries = []
    }

    var isActive: Bool { endedAt == nil }

    var latestEntry: AttackEntry? {
        entries.max { $0.recordedAt < $1.recordedAt }
    }

    var peakPain: Int {
        entries.map(\.painLevel).max() ?? 0
    }

    var duration: TimeInterval? {
        guard let endedAt else { return nil }
        return max(0, endedAt.timeIntervalSince(startedAt))
    }
}

@Model
final class AttackEntry {
    var id: UUID
    var recordedAt: Date
    var painLevel: Int
    var symptoms: [String]
    var medicines: [String]
    var triggers: [String]
    var attack: Attack?

    init(
        recordedAt: Date = .now,
        painLevel: Int,
        symptoms: [String] = [],
        medicines: [String] = [],
        triggers: [String] = [],
        attack: Attack? = nil
    ) {
        self.id = UUID()
        self.recordedAt = recordedAt
        self.painLevel = painLevel
        self.symptoms = symptoms
        self.medicines = medicines
        self.triggers = triggers
        self.attack = attack
    }
}

struct EntryDraft {
    var painLevel = 3
    var symptoms: [String] = []
    var medicines: [String] = []
    var triggers: [String] = []
}

