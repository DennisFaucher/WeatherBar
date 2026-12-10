# WeatherBar

A macOS menu bar app showing current conditions, a 24-hour hourly forecast, and a
7-day daily forecast from [Pirate Weather](https://pirateweather.net).

<img width="361" height="506" alt="image" src="https://github.com/user-attachments/assets/dd0bf255-9177-49b8-8f07-340257aebfc5" />

## Build & run

Requires macOS 13+ and a Swift toolchain.

```
./build_app.sh
open WeatherBar.app
```

Click the menu bar item, open settings, then enter your own Pirate Weather API key
and a location (city, address, or `lat, lon`). The key is stored in your login keychain.

Data refreshes every 15 minutes and after wake from sleep.

## Reading the daily range bars

Each row in the daily forecast has a bar showing that day's temperature range. The
gray track spans the lowest low to the highest high across the whole forecast. The
colored segment runs from the day's low (left) to its high (right), so a longer
segment means a bigger temperature swing and a segment further right means a warmer
day compared with the rest of the week. The blue-to-orange fade is decorative: it
always runs from blue at the low end to orange at the high end of the segment and
does not map to specific temperatures. The bar does not show when the low and high occur.

## License

MIT — see [LICENSE](LICENSE).
