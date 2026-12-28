import Foundation
import SwiftData

@Model
final class WeatherSnapshot {
    var id: UUID
    var sampledAt: Date
    var pressureHPA: Double
    var humidityPercent: Double
    var temperatureCelsius: Double
    var symbolName: String

    init(
        sampledAt: Date = .now,
        pressureHPA: Double,
        humidityPercent: Double,
        temperatureCelsius: Double,
        symbolName: String
    ) {
        self.id = UUID()
        self.sampledAt = sampledAt
        self.pressureHPA = pressureHPA
        self.humidityPercent = humidityPercent
        self.temperatureCelsius = temperatureCelsius
        self.symbolName = symbolName
    }
}

