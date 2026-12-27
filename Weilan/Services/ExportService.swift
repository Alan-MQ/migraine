import Foundation

enum ExportService {
    static func json(for attacks: [Attack]) throws -> String {
        let payload = attacks.sorted { $0.startedAt > $1.startedAt }.map { attack in
            ExportedAttack(
                startedAt: attack.startedAt,
                endedAt: attack.endedAt,
                entries: attack.entries.sorted { $0.recordedAt < $1.recordedAt }.map {
                    ExportedEntry(
                        recordedAt: $0.recordedAt,
                        painLevel: $0.painLevel,
                        symptoms: $0.symptoms,
                        medicines: $0.medicines,
                        triggers: $0.triggers
                    )
                }
            )
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return String(decoding: try encoder.encode(payload), as: UTF8.self)
    }
}

private struct ExportedAttack: Codable {
    let startedAt: Date
    let endedAt: Date?
    let entries: [ExportedEntry]
}

private struct ExportedEntry: Codable {
    let recordedAt: Date
    let painLevel: Int
    let symptoms: [String]
    let medicines: [String]
    let triggers: [String]
}

