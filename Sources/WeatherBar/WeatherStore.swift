import AppKit
import CoreLocation
import Foundation

@MainActor
final class WeatherStore: ObservableObject {
    @Published var forecast: Forecast?
    @Published var error: String?
    @Published var isLoading = false
    @Published var lastUpdated: Date?

    @Published var apiKey: String { didSet { Keychain.write(apiKey) } }
    @Published var locationName: String { didSet { defaults.set(locationName, forKey: "locationName") } }
    @Published var latitude: Double { didSet { defaults.set(latitude, forKey: "lat") } }
    @Published var longitude: Double { didSet { defaults.set(longitude, forKey: "lon") } }
    @Published var units: Units { didSet { defaults.set(units.rawValue, forKey: "units") } }

    private let defaults = UserDefaults.standard
    private var timer: Timer?
    private let refreshInterval: TimeInterval = 15 * 60

    var isConfigured: Bool { !apiKey.isEmpty && !(latitude == 0 && longitude == 0) }

    init() {
        apiKey = Keychain.read() ?? ""
        locationName = defaults.string(forKey: "locationName") ?? ""
        latitude = defaults.double(forKey: "lat")
        longitude = defaults.double(forKey: "lon")
        units = Units(rawValue: defaults.string(forKey: "units") ?? "") ?? .us

        timer = Timer.scheduledTimer(withTimeInterval: refreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.refresh() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            // Give the network a moment to come back after sleep.
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                await self?.refresh()
            }
        }
        Task { await refresh() }
    }

    // MARK: Menu bar text

    var menuBarTitle: String {
        guard let t = forecast?.currently?.temperature else { return isConfigured ? "…" : "Setup" }
        return "\(Int(t.rounded()))°"
    }

    var menuBarSymbol: String {
        isConfigured ? WeatherIcon.symbol(forecast?.currently?.icon) : "gearshape"
    }

    // MARK: Fetching

    func refresh() async {
        guard isConfigured else { return }
        isLoading = true
        defer { isLoading = false }

        // The key travels in the URL path (Pirate Weather's scheme), so never log or display the URL.
        let key = apiKey.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? apiKey
        guard let url = URL(string: "https://api.pirateweather.net/forecast/\(key)/\(latitude),\(longitude)?units=\(units.rawValue)&exclude=minutely") else {
            error = "Invalid API key or location."
            return
        }
        do {
            let (data, resp) = try await URLSession.shared.data(from: url)
            if let http = resp as? HTTPURLResponse, http.statusCode != 200 {
                switch http.statusCode {
                case 401, 403: error = "API key rejected (HTTP \(http.statusCode))."
                case 429: error = "Rate limit reached (HTTP 429)."
                default: error = "Server returned HTTP \(http.statusCode)."
                }
                return
            }
            forecast = try JSONDecoder().decode(Forecast.self, from: data)
            lastUpdated = Date()
            error = nil
        } catch let e as URLError {
            error = e.localizedDescription
        } catch {
            self.error = "Couldn't read the forecast response."
        }
    }

    /// Accepts "lat, lon" or a place name.
    func setLocation(from text: String) async -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        if parts.count == 2, let la = Double(parts[0]), let lo = Double(parts[1]),
           abs(la) <= 90, abs(lo) <= 180 {
            latitude = la; longitude = lo
            locationName = String(format: "%.3f, %.3f", la, lo)
            return nil
        }
        do {
            let marks = try await CLGeocoder().geocodeAddressString(trimmed)
            guard let m = marks.first, let c = m.location?.coordinate else { return "Location not found." }
            latitude = c.latitude; longitude = c.longitude
            locationName = [m.locality, m.administrativeArea].compactMap { $0 }.joined(separator: ", ")
            if locationName.isEmpty { locationName = m.name ?? trimmed }
            return nil
        } catch {
            return "Couldn't look up that location."
        }
    }
}
