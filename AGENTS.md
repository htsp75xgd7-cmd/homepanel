# Repository Guidelines

## Project Structure & Module Organization

Homepanel is a native Flutter fork of Koti. `lib/main.dart` composes the app, session and optional local services. Home Assistant clients in `lib/api/` feed stores in `lib/store/`. Widgets and the dashboard editor reuse entity state and registry data. Extend these services before adding another connection or store. The optional Home Assistant integration is in `custom_components/koti/`. Preserve its domain and the existing Android application ID unless an approved migration says otherwise.

The Android app is Kotlin in `android/app/src/main/`. Use platform channels for device APIs. Keep dashboard and screensaver rendering in Flutter and camera frames in Android. The reference MB1001 runs Android 13 Go on ARM32. Keep API 24 as the minimum, Java and Kotlin bytecode at JVM 11, and the Gradle daemon on JDK 21.

## Build, Test, and Development Commands

- `flutter pub get`
- `flutter analyze`
- `flutter test`, or `flutter test test/app_update_test.dart` for one suite.
- `flutter build apk --release --target-platform android-arm`

Use an empty `.env` for APK builds because Flutter bundles it. Preserve signing configuration, R8, and resource shrinking. Test hardware behavior on the MB1001 before claiming it works. Keep APK installation, application ID or signing changes, and production Home Assistant operations behind explicit approval.

## Implementation Boundaries

Keep the dashboard and existing integrations working. Add Phase 2 settings to the typed, versioned [configuration store](docs/CONFIGURATION.md). Migrate legacy values on load; never add camera, credentials or recovery controls to the remote schema. No Google Play Services requirement, runtime internet dependency, WebViews, device provisioning or root. Device Owner provisioning stays prohibited until removal and recovery have been implemented and reviewed. See `docs/ROADMAP.md` for milestone gates, `docs/ANDROID_COMPATIBILITY.md` for validation, and `NOTICE.md` for attribution.
