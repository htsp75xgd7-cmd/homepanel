# Homepanel

Homepanel is an independent fork of Koti for a permanently powered Home Assistant wall tablet. The reference MB1001 (TPC1013_EEA) is an Android 13 Go/API 33, ARM32 device with 2 GB RAM and a 1280 × 800 landscape display. Core features must work on a local network with WAN and Google Play Services disabled.

The Android launcher label supplies the Flutter name through package metadata. Override the Android Gradle property `homepanelAppName` to change it. The Android package remains `com.koti.dashboard`, with the existing preference keys, signing configuration, and Home Assistant integration domain.

Updates are sideloaded by default. A build may opt in to an independent HTTPS release feed via `--dart-define=HOMEPANEL_UPDATE_FEED=<https-release-json-url>`. The feed uses GitHub Releases-compatible JSON (`tag_name`, `body`, `assets` with `name` and `browser_download_url`). Established package identity and signer checks still apply. The feed is optional and its absence disables release requests and polling.

See [LICENSE](../LICENSE) and [NOTICE](../NOTICE.md) for attribution. [Roadmap](ROADMAP.md) tracks verified and pending work.
