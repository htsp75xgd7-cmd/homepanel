# Android Compatibility

Reference device: MB1001/TPC1013_EEA, Android 13 Go (API 33), 2 GB RAM, and `armeabi-v7a`. Preserve min SDK 24, Android application ID `com.koti.dashboard`, and JVM 11 bytecode.

Build with Flutter 3.50.1, Dart 3.14.0, JDK 21, Gradle 9.5.0, AGP 9.3.1, Kotlin plugin 2.4.20, Android SDK 36, and NDK 28.2.13676358. Run `flutter build apk --release --target-platform android-arm` with an empty `.env`.

Use `apksigner verify` for the signature, `aapt dump badging` for application metadata, and `unzip -Z -1` for the packaged native ABIs. The phase-1 ARM32 build started on the reference tablet and reached setup. A matching signer is required for `adb install -r build/app/outputs/flutter-apk/app-release.apk`. Install on the tablet only with approval. Re-test HA connectivity, fullscreen, camera, and extended low-RAM uptime for later milestones.
