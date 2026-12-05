import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: WeatherStore
    @State private var showSettings = false

    // A fixed size avoids MenuBarExtra's panel failing to shrink (ghost shadow).
    private let popoverHeight: CGFloat = 500

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    if showSettings || !store.isConfigured {
                        SettingsView(done: { showSettings = false })
                    } else {
                        ForecastView()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            Divider()
            footer
        }
        .padding(14)
        .frame(width: 360, height: popoverHeight, alignment: .top)
    }

    private var footer: some View {
        HStack(spacing: 10) {
            if let t = store.lastUpdated {
                Text("Updated \(t.formatted(.dateTime.weekday(.abbreviated).hour().minute()))")
                    .font(.caption2).foregroundStyle(.secondary)
            }
            Spacer()
            if store.isLoading { ProgressView().controlSize(.small) }
            Button { Task { await store.refresh() } } label: { Image(systemName: "arrow.clockwise") }
                .help("Refresh").disabled(!store.isConfigured)
            Button { showSettings.toggle() } label: { Image(systemName: "gearshape") }
                .help("Settings")
            Button { NSApplication.shared.terminate(nil) } label: { Image(systemName: "power") }
                .help("Quit")
        }
        .buttonStyle(.borderless)
    }
}

struct ForecastView: View {
    @EnvironmentObject var store: WeatherStore

    var body: some View {
        if let f = store.forecast, let now = f.currently {
            VStack(alignment: .leading, spacing: 14) {
                current(now, f)
                if let alerts = f.alerts, !alerts.isEmpty { alertsView(alerts) }
                hourly(f)
                daily(f)
                Text("Powered by Pirate Weather")
                    .font(.caption2).foregroundStyle(.tertiary)
            }
            if let err = store.error { errorText(err) }
        } else if let err = store.error {
            errorText(err)
        } else {
            HStack { ProgressView().controlSize(.small); Text("Loading…") }
        }
    }

    private func errorText(_ e: String) -> some View {
        Label(e, systemImage: "exclamationmark.triangle.fill")
            .font(.caption).foregroundStyle(.orange)
    }

    private func current(_ now: DataPoint, _ f: Forecast) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.locationName).font(.headline)
            HStack(spacing: 12) {
                Image(systemName: WeatherIcon.symbol(now.icon))
                    .symbolRenderingMode(.multicolor).font(.system(size: 38))
                VStack(alignment: .leading) {
                    Text(temp(now.temperature)).font(.system(size: 38, weight: .light))
                    Text(now.summary ?? "").font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    detail("Feels", temp(now.apparentTemperature))
                    detail("Humidity", pct(now.humidity))
                    detail("Wind", now.windSpeed.map { "\(Int($0.rounded())) \(store.units.speed)" } ?? "–")
                    if let uv = now.uvIndex { detail("UV", String(Int(uv.rounded()))) }
                }
            }
            if let s = f.hourly?.summary { Text(s).font(.caption).foregroundStyle(.secondary) }
        }
    }

    private func detail(_ k: String, _ v: String) -> some View {
        HStack(spacing: 4) {
            Text(k).foregroundStyle(.secondary)
            Text(v).monospacedDigit()
        }.font(.caption)
    }

    private func alertsView(_ alerts: [Forecast.Alert]) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(alerts.prefix(3)) { a in
                Label(a.title ?? "Weather alert", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption).foregroundStyle(.red)
            }
        }
    }

    private func hourly(_ f: Forecast) -> some View {
        let hours = Array((f.hourly?.data ?? []).prefix(24))
        let fmt = formatter("ha", f.tz)
        return VStack(alignment: .leading, spacing: 6) {
            Text("HOURLY").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(hours) { h in
                        VStack(spacing: 4) {
                            Text(fmt.string(from: h.date).lowercased()).font(.caption2).foregroundStyle(.secondary)
                            Image(systemName: WeatherIcon.symbol(h.icon))
                                .symbolRenderingMode(.multicolor).frame(height: 18)
                            Text(temp(h.temperature)).font(.callout).monospacedDigit()
                            Text((h.precipProbability ?? 0) >= 0.1 ? pct(h.precipProbability) : " ")
                                .font(.caption2).foregroundStyle(.cyan)
                        }
                    }
                }.padding(.vertical, 2)
            }
        }
    }

    private func daily(_ f: Forecast) -> some View {
        let days = Array((f.daily?.data ?? []).prefix(7))
        let fmt = formatter("EEE", f.tz)
        let lo = days.compactMap(\.low).min() ?? 0
        let hi = days.compactMap(\.high).max() ?? 1
        return VStack(alignment: .leading, spacing: 6) {
            Text("DAILY").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
            ForEach(Array(days.enumerated()), id: \.element.id) { i, d in
                HStack(spacing: 8) {
                    Text(i == 0 ? "Today" : fmt.string(from: d.date)).frame(width: 46, alignment: .leading)
                    Image(systemName: WeatherIcon.symbol(d.icon))
                        .symbolRenderingMode(.multicolor).frame(width: 22)
                    Text((d.precipProbability ?? 0) >= 0.1 ? pct(d.precipProbability) : "")
                        .font(.caption2).foregroundStyle(.cyan).frame(width: 30, alignment: .trailing)
                    Text(temp(d.low)).foregroundStyle(.secondary).monospacedDigit().frame(width: 36, alignment: .trailing)
                    RangeBar(low: d.low ?? lo, high: d.high ?? hi, min: lo, max: hi)
                    Text(temp(d.high)).monospacedDigit().frame(width: 36, alignment: .trailing)
                }.font(.callout)
            }
        }
    }

    // MARK: helpers
    private func temp(_ v: Double?) -> String { v.map { "\(Int($0.rounded()))°" } ?? "–" }
    private func pct(_ v: Double?) -> String { v.map { "\(Int(($0 * 100).rounded()))%" } ?? "–" }
    private func formatter(_ format: String, _ tz: TimeZone) -> DateFormatter {
        let f = DateFormatter(); f.dateFormat = format; f.timeZone = tz; return f
    }
}

struct RangeBar: View {
    let low: Double, high: Double, min: Double, max: Double
    var body: some View {
        GeometryReader { g in
            let span = Swift.max(max - min, 1)
            let x0 = (low - min) / span * g.size.width
            let x1 = (high - min) / span * g.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule()
                    .fill(LinearGradient(colors: [.cyan, .orange], startPoint: .leading, endPoint: .trailing))
                    .frame(width: Swift.max(x1 - x0, 4)).offset(x: x0)
            }
        }.frame(height: 4)
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: WeatherStore
    var done: () -> Void
    @State private var key = ""
    @State private var place = ""
    @State private var message: String?
    @State private var busy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Settings").font(.headline)
            VStack(alignment: .leading, spacing: 3) {
                Text("Pirate Weather API key").font(.caption).foregroundStyle(.secondary)
                SecureField("API key", text: $key).textFieldStyle(.roundedBorder)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("Location (city, address, or “lat, lon”)").font(.caption).foregroundStyle(.secondary)
                TextField("e.g. St. Louis, MO", text: $place)
                    .textFieldStyle(.roundedBorder).onSubmit(save)
            }
            Picker("Units", selection: $store.units) {
                ForEach(Units.allCases) { Text($0.label).tag($0) }
            }.pickerStyle(.segmented).labelsHidden()
            HStack {
                if let m = message { Text(m).font(.caption).foregroundStyle(.orange) }
                Spacer()
                if busy { ProgressView().controlSize(.small) }
                Button("Save", action: save).keyboardShortcut(.defaultAction)
                    .disabled(busy || key.isEmpty || place.isEmpty)
            }
        }
        .onAppear { key = store.apiKey; place = store.locationName }
    }

    private func save() {
        busy = true; message = nil
        Task {
            let err = await store.setLocation(from: place)
            busy = false
            if let err { message = err; return }
            store.apiKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
            await store.refresh()
            if store.error == nil { done() } else { message = store.error }
        }
    }
}
