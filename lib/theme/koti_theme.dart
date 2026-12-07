import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/clockboard_options.dart';
import '../models/panel_configuration.dart';
import '../store/configuration_store.dart';
import 'tokens.dart';

export '../models/panel_configuration.dart' show ScreensaverMotion;

class ThemeController extends ChangeNotifier {
  ThemeController({ConfigurationStore? configuration})
      : configuration = configuration ?? ConfigurationStore() {
    this.configuration.addListener(_onConfigurationChanged);
  }

  final ConfigurationStore configuration;
  final Color accentColor = KotiTokens.defaultAccent;

  DeviceConfiguration get _device => configuration.current.device;
  ThemeConfiguration get _theme => configuration.current.theme;

  ColorModePref get colorMode => _theme.colorMode;
  double get cardTransparency => _theme.cardTransparency;
  double get animationSpeed => _theme.animationSpeed;
  bool get entranceAnimationsEnabled => _theme.entranceAnimations;
  bool get smartRowSortingEnabled => configuration.current.dashboard.smartRowSorting;
  bool get parallaxEnabled => _theme.parallax;
  int get screensaverTimeoutMinutes => _device.timeoutMinutes;
  bool get fullscreenEnabled => _device.fullscreen;
  bool get keepScreenOnEnabled => _device.keepScreenOn;
  bool get screensaverShowClock => _device.showClock;
  bool get screensaverShowWeather => _device.showWeather;
  ScreensaverMotion get screensaverMotion => _device.screensaver;
  ClockboardOptions get clockboard => _device.clockboard;
  double? get displayBrightness => _device.brightness;

  bool? _appliedFullscreen;
  bool? _appliedKeepAwake;
  double? _appliedBrightness;

  Future<void> load({required String deviceId}) async {
    final prefs = await SharedPreferences.getInstance();
    final colorMode = ColorModePref.values.firstWhere(
      (mode) => mode.name == prefs.getString('koti_theme_color_mode'),
      orElse: () => ColorModePref.system,
    );
    final screensaver = ScreensaverMotion.values.firstWhere(
      (mode) => mode.name == prefs.getString('koti_theme_saver_motion'),
      orElse: () => ScreensaverMotion.clockboard,
    );
    final legacyClockboard = ClockboardOptions.decode(prefs.getString('homepanel_clockboard_v1'));
    ClockboardOptions options;
    try {
      options = readClockboard(legacyClockboard.toJson());
    } catch (_) {
      options = const ClockboardOptions();
    }
    await configuration.load(PanelConfiguration(
      deviceId: deviceId,
      theme: ThemeConfiguration(
        colorMode: colorMode,
        cardTransparency: (prefs.getDouble('koti_theme_transparency') ?? 1).clamp(0, 1),
        animationSpeed: (prefs.getDouble('koti_theme_anim_speed') ?? 1).clamp(0, 3),
        entranceAnimations: prefs.getBool('koti_theme_entrance_anim') ?? true,
        parallax: prefs.getBool('koti_theme_parallax') ?? true,
      ),
      dashboard: DashboardConfiguration(
        smartRowSorting: prefs.getBool('koti_theme_smart_row') ?? true,
      ),
      device: DeviceConfiguration(
        timeoutMinutes: (prefs.getInt('koti_theme_screensaver_minutes') ?? 0).clamp(0, 1440),
        screensaver: screensaver,
        showClock: prefs.getBool('koti_theme_saver_clock') ?? true,
        showWeather: prefs.getBool('koti_theme_saver_weather') ?? true,
        fullscreen: prefs.getBool('koti_theme_fullscreen') ?? true,
        keepScreenOn: prefs.getBool('koti_theme_keep_screen_on') ?? true,
        clockboard: options,
      ),
    ));
  }

  void _onConfigurationChanged() {
    if (_appliedKeepAwake != keepScreenOnEnabled) {
      _appliedKeepAwake = keepScreenOnEnabled;
      _applyKeepScreenOn();
    }
    if (_appliedFullscreen != fullscreenEnabled) {
      _appliedFullscreen = fullscreenEnabled;
      _applyFullscreen();
    }
    if (_appliedBrightness != displayBrightness) {
      _appliedBrightness = displayBrightness;
      unawaited(_applyBrightness(displayBrightness));
    }
    notifyListeners();
  }

  Future<void> _applyBrightness(double? value) async {
    try {
      if (value == null) {
        await ScreenBrightness().resetApplicationScreenBrightness();
      } else {
        await ScreenBrightness().setApplicationScreenBrightness(value);
      }
    } catch (_) {}
  }

  void _applyFullscreen() {
    SystemChrome.setEnabledSystemUIMode(
      fullscreenEnabled ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
    // immersiveSticky alone isn't sticky enough in practice: the keyboard,
    // system dialogs, or a resume can bring the bars back for good on some
    // devices (seen on the LG wall tablet). Whenever Android reports the
    // bars became visible, quietly hide them again a few seconds later.
    SystemChrome.setSystemUIChangeCallback(!fullscreenEnabled
        ? null
        : (visible) async {
            if (!visible) return;
            await Future.delayed(const Duration(seconds: 3));
            if (fullscreenEnabled) {
              await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
            }
          });
  }

  /// Re-hides the system bars if fullscreen is on — called on app resume.
  void reassertFullscreen() {
    if (fullscreenEnabled) _applyFullscreen();
  }

  void _applyKeepScreenOn() {
    // No-op off Android (tests, desktop): the channel simply isn't there.
    const MethodChannel('koti/native')
        .invokeMethod('setKeepScreenOn', {'on': keepScreenOnEnabled})
        .catchError((_) => null);
  }

  Future<void> _changeDevice(DeviceConfiguration Function(DeviceConfiguration) update) =>
      configuration.updateLocal((snapshot) => snapshot.copyWith(device: update(snapshot.device)));

  Future<void> _changeTheme(ThemeConfiguration Function(ThemeConfiguration) update) =>
      configuration.updateLocal((snapshot) => snapshot.copyWith(theme: update(snapshot.theme)));

  void _persist(Future<void> change) {
    unawaited(change.catchError((Object error, StackTrace stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
    }));
  }

  Future<void> resetToDefaults() => configuration.resetToDefaults();

  void setKeepScreenOnEnabled(bool value) =>
      _persist(_changeDevice((device) => device.copyWith(keepScreenOn: value)));

  void setColorMode(ColorModePref value) =>
      _persist(_changeTheme((theme) => theme.copyWith(colorMode: value)));

  void setCardTransparency(double value) =>
      _persist(_changeTheme((theme) => theme.copyWith(cardTransparency: value)));

  void setAnimationSpeed(double value) =>
      _persist(_changeTheme((theme) => theme.copyWith(animationSpeed: value)));

  void setEntranceAnimationsEnabled(bool value) =>
      _persist(_changeTheme((theme) => theme.copyWith(entranceAnimations: value)));

  void setSmartRowSortingEnabled(bool value) =>
      _persist(configuration.updateLocal((snapshot) =>
          snapshot.copyWith(dashboard: DashboardConfiguration(smartRowSorting: value))));

  void setParallaxEnabled(bool value) =>
      _persist(_changeTheme((theme) => theme.copyWith(parallax: value)));

  void setScreensaverTimeoutMinutes(int value) =>
      _persist(_changeDevice((device) => device.copyWith(timeoutMinutes: value)));

  void setFullscreenEnabled(bool value) =>
      _persist(_changeDevice((device) => device.copyWith(fullscreen: value)));

  void setScreensaverShowClock(bool value) =>
      _persist(_changeDevice((device) => device.copyWith(showClock: value)));

  void setScreensaverShowWeather(bool value) =>
      _persist(_changeDevice((device) => device.copyWith(showWeather: value)));

  Future<void> setClockboard(ClockboardOptions options, {required int timeoutMinutes}) =>
      _changeDevice((device) => device.copyWith(
            clockboard: options,
            timeoutMinutes: timeoutMinutes,
            screensaver: ScreensaverMotion.clockboard,
          ));

  void setScreensaverMotion(ScreensaverMotion value) =>
      _persist(_changeDevice((device) => device.copyWith(screensaver: value)));

  Future<void> saveDisplayBrightness(double value) =>
      _changeDevice((device) => device.copyWith(brightness: value));

  @override
  void dispose() {
    configuration.removeListener(_onConfigurationChanged);
    configuration.dispose();
    super.dispose();
  }

  KotiTokens tokensFor(BuildContext context) {
    final systemBrightness = MediaQuery.platformBrightnessOf(context);
    final brightness = switch (colorMode) {
      ColorModePref.system => systemBrightness,
      ColorModePref.light => Brightness.light,
      ColorModePref.dark => Brightness.dark,
    };
    return KotiTokens(
      brightness: brightness,
      accentColor: accentColor,
      cardTransparency: cardTransparency,
    );
  }
}

/// Makes the resolved [KotiTokens] available to the widget tree without
/// forcing a full-tree rebuild on every theme tweak — widgets that only
/// need tokens can read via [KotiTheme.of].
class KotiTheme extends InheritedWidget {
  final KotiTokens tokens;

  const KotiTheme({super.key, required this.tokens, required super.child});

  static KotiTokens of(BuildContext context) {
    final widget = context.dependOnInheritedWidgetOfExactType<KotiTheme>();
    assert(widget != null, 'No KotiTheme found in context');
    return widget!.tokens;
  }

  @override
  bool updateShouldNotify(KotiTheme oldWidget) => oldWidget.tokens != tokens;
}
