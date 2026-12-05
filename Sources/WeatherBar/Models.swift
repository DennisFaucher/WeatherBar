import Foundation

/// Pirate Weather (Dark Sky compatible) response. Every field is optional so a
/// missing value never fails the whole decode.
struct Forecast: Decodable {
    let latitude: Double?
    let longitude: Double?
    let timezone: String?
    let currently: DataPoint?
    let hourly: Block?
    let daily: Block?
    let alerts: [Alert]?

    struct Block: Decodable {
        let summary: String?
        let icon: String?
        let data: [DataPoint]?
    }

    struct Alert: Decodable, Identifiable {
        let title: String?
        let description: String?
        let uri: String?
        var id: String { (title ?? "") + (uri ?? "") }
    }

    var tz: TimeZone { timezone.flatMap(TimeZone.init(identifier:)) ?? .current }
}

struct DataPoint: Decodable, Identifiable {
    let time: TimeInterval
    let summary: String?
    let icon: String?
    let temperature: Double?
    let apparentTemperature: Double?
    let temperatureHigh: Double?
    let temperatureLow: Double?
    let temperatureMax: Double?
    let temperatureMin: Double?
    let precipProbability: Double?
    let precipIntensity: Double?
    let humidity: Double?
    let windSpeed: Double?
    let windGust: Double?
    let uvIndex: Double?
    let cloudCover: Double?
    let pressure: Double?
    let visibility: Double?

    var id: TimeInterval { time }
    var date: Date { Date(timeIntervalSince1970: time) }
    var high: Double? { temperatureHigh ?? temperatureMax }
    var low: Double? { temperatureLow ?? temperatureMin }
}

enum Units: String, CaseIterable, Identifiable {
    case us, ca
    var id: String { rawValue }
    var label: String { self == .us ? "°F · mph" : "°C · km/h" }
    var speed: String { self == .us ? "mph" : "km/h" }
}

enum WeatherIcon {
    static func symbol(_ icon: String?) -> String {
        switch icon {
        case "clear-day": return "sun.max.fill"
        case "clear-night": return "moon.stars.fill"
        case "rain": return "cloud.rain.fill"
        case "snow": return "cloud.snow.fill"
        case "sleet": return "cloud.sleet.fill"
        case "wind": return "wind"
        case "fog": return "cloud.fog.fill"
        case "cloudy": return "cloud.fill"
        case "partly-cloudy-day": return "cloud.sun.fill"
        case "partly-cloudy-night": return "cloud.moon.fill"
        case "hail": return "cloud.hail.fill"
        case "thunderstorm": return "cloud.bolt.rain.fill"
        case "tornado": return "tornado"
        default: return "cloud.fill"
        }
    }
}
