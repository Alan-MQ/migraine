import CoreLocation
import Foundation
import SwiftData
import SwiftUI
import WeatherKit

struct WeatherReading {
    let sampledAt: Date
    let pressureHPA: Double
    let humidityPercent: Double
    let temperatureCelsius: Double
    let symbolName: String
    let conditionDescription: String
}

@MainActor
final class WeilanWeatherService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var reading: WeatherReading?
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private let locationManager = CLLocationManager()
    private var modelContext: ModelContext?
    private var hasStarted = false

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func start(using context: ModelContext) {
        modelContext = context
        guard !hasStarted else { return }
        hasStarted = true
        refresh()
    }

    func refresh() {
        errorMessage = nil
        isLoading = true

        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            if let location = locationManager.location {
                Task { await loadWeather(for: location) }
            } else {
                locationManager.requestLocation()
            }
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            isLoading = false
            errorMessage = "需要定位权限才能读取本地天气"
        @unknown default:
            isLoading = false
            errorMessage = "无法读取定位权限状态"
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard manager.authorizationStatus == .authorizedAlways ||
                manager.authorizationStatus == .authorizedWhenInUse else { return }
        manager.requestLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            isLoading = false
            errorMessage = "没有获取到当前位置"
            return
        }
        Task { await loadWeather(for: location) }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        isLoading = false
        errorMessage = "定位失败：\(error.localizedDescription)"
    }

    private func loadWeather(for location: CLLocation) async {
        do {
            let weather = try await WeatherKit.WeatherService.shared.weather(for: location)
            let current = weather.currentWeather
            let reading = WeatherReading(
                sampledAt: .now,
                pressureHPA: current.pressure.converted(to: .hectopascals).value,
                humidityPercent: current.humidity * 100,
                temperatureCelsius: current.temperature.converted(to: .celsius).value,
                symbolName: current.symbolName,
                conditionDescription: current.condition.description
            )
            self.reading = reading
            saveSnapshot(reading)
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = "天气获取失败：\(error.localizedDescription)"
        }
    }

    private func saveSnapshot(_ reading: WeatherReading) {
        guard let modelContext else { return }
        let snapshot = WeatherSnapshot(
            sampledAt: reading.sampledAt,
            pressureHPA: reading.pressureHPA,
            humidityPercent: reading.humidityPercent,
            temperatureCelsius: reading.temperatureCelsius,
            symbolName: reading.symbolName
        )
        modelContext.insert(snapshot)
        do {
            try modelContext.save()
        } catch {
            // 天气保存失败不能影响发作记录。
        }
    }
}

