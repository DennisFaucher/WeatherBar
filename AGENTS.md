# Agent Guide

## Project overview

WeatherBar is a macOS 13+ SwiftUI menu bar app. It fetches current conditions and hourly/daily forecasts from Pirate Weather, and shows them in a `MenuBarExtra` panel.

## Build and run

- `swift build` builds the Swift package in debug mode.
- `./build_app.sh` builds the release executable and packages it as `WeatherBar.app`.
- `open WeatherBar.app` launches the packaged app after building.

The package has one executable target and no test target or test source files. There is no separate lint command configured in the repository. The app bundle script uses macOS `codesign` and sets `LSUIElement` so the app runs without a Dock icon; bundle creation therefore requires macOS. The script removes an existing `WeatherBar.app` before rebuilding it.

## Structure and data flow

- `Sources/WeatherBar/WeatherBarApp.swift` owns the single `WeatherStore` and injects it into the menu bar panel as an environment object.
- `Sources/WeatherBar/Views.swift` contains the panel, forecast display, settings form, and reusable daily temperature range bar. Settings calls the store to geocode a place or accept coordinates, persists the API key, then fetches a forecast.
- `Sources/WeatherBar/WeatherStore.swift` is the `@MainActor` observable state and coordination layer. It loads persisted settings, refreshes on startup, every 15 minutes, and after waking from sleep, and exposes location lookup and refresh operations to the views.
- `Sources/WeatherBar/Models.swift` defines the optional-field `Decodable` forecast model, units, and mapping from Pirate Weather icon names to SF Symbols. Hourly and daily timestamps are Unix seconds; the forecast timezone is used for displayed dates when available.
- `Sources/WeatherBar/Keychain.swift` stores the Pirate Weather API key in the login keychain. Other preferences (location name, coordinates, units) use `UserDefaults` in the store.

The forecast request is made directly with `URLSession` in the store. The API key is part of the request URL path, so do not log or display the complete URL or expose the key in diagnostics.

## Conventions and behavior to preserve

- Keep weather-response properties optional so missing fields do not prevent decoding an otherwise useful forecast. Views should provide fallback display values for absent data.
- Keep UI-facing store state and mutations on the main actor; the store is explicitly `@MainActor`, and timer/notification callbacks hop back to it using `Task { @MainActor in ... }`.
- Preserve the distinction between secret and non-secret preferences: API keys go through `Keychain`, while location and units use `UserDefaults`.
- Coordinate input accepts `latitude, longitude` only when there are exactly two numeric values within ±90 and ±180; other input is looked up with `CLGeocoder`.
- `isConfigured` treats `(0, 0)` as an unset location, so that exact coordinate pair cannot currently be configured.
- Unit choices are defined in `Units` and passed to the API using their raw values. Keep the display labels and API values aligned if adding units.
- The forecast panel uses a fixed 360×500 frame to avoid a `MenuBarExtra` panel resizing artifact; account for that constraint when changing its layout.

## Verification

After Swift changes, run `swift build`. For a packaged-app check on macOS, run `./build_app.sh` and launch with `open WeatherBar.app`. No automated tests or lint workflow are present in the repository at this time.
