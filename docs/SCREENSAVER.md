# Clockboard

Open Display → Clockboard settings to enable the inactivity timeout, choose the clock size, date format and layout, and preview before saving. Clockboard defaults to a black landscape split layout with a German 24-hour clock. The previous clock styles remain available under Screensaver style.

Enter calendar entities as `calendar.name=#RRGGBB`, one per line. The development defaults are `calendar.privat` (#5E9BFF), `calendar.arbeit` (#BF5AF2), and `calendar.abfallkalender` (#65C466). Clockboard uses `calendar.get_events` from Home Assistant's local service response every five minutes by default. It queries both today and tomorrow, respects the exclusive end of all-day events, and displays timed events in the tablet's local time zone. At 20:00 it switches to tomorrow; an earlier switch when today is empty is optional. During a failure it marks the previous successful snapshot as offline. The cache is in memory for the active Home Assistant session.

Weather uses `weather.forecast_home` by default. Clockboard displays the current entity temperature, condition, and a bundled icon. It makes no external weather calls.

Night mode defaults to 22:00–07:00 and uses a red palette with configurable brightness. Clockboard restores prior application brightness on dismissal or pause. Discrete pixel shifts use a 4 logical pixel range at five-minute intervals by default. Touch exits the screensaver and resets the inactivity timer.

The widget layout and agenda logic are tested locally. Live calendar data, panel brightness, and extended runtime still need reference-device verification. Camera wake-up belongs to Milestone C.
