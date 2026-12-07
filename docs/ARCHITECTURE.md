# Architecture

Flutter owns presentation, stores, and HA connectivity. `lib/main.dart` initializes preferences, session stores, and optional services. `lib/api/ha_rest_client.dart` and `lib/api/ha_websocket_client.dart` reuse HA credentials and TLS validation; the WebSocket client reconnects with backoff. `lib/store/state_store.dart` serves entity state to the dashboard. Android secure storage retains the HA access token. Preferences retain non-secret connection and display settings.

The [central configuration store](CONFIGURATION.md) publishes validated, versioned device, dashboard and theme snapshots. `AppShell` owns the dashboard inactivity timer and screensaver overlay. `ThemeController` persists fullscreen, keep-awake and Clockboard options. `ClockboardScreen` handles its foreground clock, weather and brightness lifecycle. `ClockboardAgenda` uses the session REST client and keeps the last successful calendar response in memory. The application reapplies fullscreen on resume. A shared panel lifecycle controller is planned for Milestone C.

The existing `koti/native` channel dispatches brightness-related keep-awake, home settings, package installer, BLE, NSD, device sensors and controls, and audio operations. `koti/ble` streams BLE advertisements. A future motion-specific channel will report events and diagnostics, with native Kotlin owning the camera and its resources.
