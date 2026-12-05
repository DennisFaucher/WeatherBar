# WeatherBar

A macOS menu bar app showing current conditions, a 24-hour hourly forecast, and a
7-day daily forecast from [Pirate Weather](https://pirateweather.net).

## Build & run

Requires macOS 13+ and a Swift toolchain.

```
./build_app.sh
open WeatherBar.app
```

Click the menu bar item, open settings, then enter your own Pirate Weather API key
and a location (city, address, or `lat, lon`). The key is stored in your login keychain.

Data refreshes every 15 minutes and after wake from sleep.

## License

MIT — see [LICENSE](LICENSE).
