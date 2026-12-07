import 'dart:convert';

import '../theme/tokens.dart';
import 'clockboard_options.dart';

enum ScreensaverMotion { clockboard, hop, bounce }

class NewerConfigurationSchema extends FormatException {
  const NewerConfigurationSchema() : super('Configuration requires a newer Homepanel version');
}

class DeviceConfiguration {
  const DeviceConfiguration({
    this.timeoutMinutes = 0,
    this.screensaver = ScreensaverMotion.clockboard,
    this.showClock = true,
    this.showWeather = true,
    this.clockboard = const ClockboardOptions(),
    this.fullscreen = true,
    this.keepScreenOn = true,
    this.brightness,
    this.cameraMotionEnabled = false,
  });

  final int timeoutMinutes;
  final ScreensaverMotion screensaver;
  final bool showClock;
  final bool showWeather;
  final ClockboardOptions clockboard;
  final bool fullscreen;
  final bool keepScreenOn;
  final double? brightness;
  final bool cameraMotionEnabled;

  DeviceConfiguration copyWith({
    int? timeoutMinutes,
    ScreensaverMotion? screensaver,
    bool? showClock,
    bool? showWeather,
    ClockboardOptions? clockboard,
    bool? fullscreen,
    bool? keepScreenOn,
    double? brightness,
    bool? cameraMotionEnabled,
  }) =>
      DeviceConfiguration(
        timeoutMinutes: timeoutMinutes ?? this.timeoutMinutes,
        screensaver: screensaver ?? this.screensaver,
        showClock: showClock ?? this.showClock,
        showWeather: showWeather ?? this.showWeather,
        clockboard: clockboard ?? this.clockboard,
        fullscreen: fullscreen ?? this.fullscreen,
        keepScreenOn: keepScreenOn ?? this.keepScreenOn,
        brightness: brightness ?? this.brightness,
        cameraMotionEnabled: cameraMotionEnabled ?? this.cameraMotionEnabled,
      );

  Map<String, Object?> toJson() => {
        'timeoutMinutes': timeoutMinutes,
        'screensaver': screensaver.name,
        'showClock': showClock,
        'showWeather': showWeather,
        'clockboard': clockboard.toJson(),
        'fullscreen': fullscreen,
        'keepScreenOn': keepScreenOn,
        'brightness': brightness,
        'cameraMotionEnabled': cameraMotionEnabled,
      };

  factory DeviceConfiguration.fromJson(Map<String, dynamic> json) {
    _checkKeys(json, const DeviceConfiguration().toJson().keys);
    return DeviceConfiguration(
      timeoutMinutes: _integer(json['timeoutMinutes'], 0, 1440),
      screensaver: ScreensaverMotion.values.byName(json['screensaver'] as String),
      showClock: json['showClock'] as bool,
      showWeather: json['showWeather'] as bool,
      clockboard: readClockboard(json['clockboard'] as Map<String, dynamic>),
      fullscreen: json['fullscreen'] as bool,
      keepScreenOn: json['keepScreenOn'] as bool,
      brightness: json['brightness'] == null ? null : _decimal(json['brightness'], 0, 1),
      cameraMotionEnabled: json['cameraMotionEnabled'] as bool,
    );
  }
}

class DashboardConfiguration {
  const DashboardConfiguration({this.smartRowSorting = true});

  final bool smartRowSorting;

  Map<String, Object?> toJson() => {'smartRowSorting': smartRowSorting};

  factory DashboardConfiguration.fromJson(Map<String, dynamic> json) {
    _checkKeys(json, const DashboardConfiguration().toJson().keys);
    return DashboardConfiguration(smartRowSorting: json['smartRowSorting'] as bool);
  }
}

class ThemeConfiguration {
  const ThemeConfiguration({
    this.colorMode = ColorModePref.system,
    this.cardTransparency = 1,
    this.animationSpeed = 1,
    this.entranceAnimations = true,
    this.parallax = true,
  });

  final ColorModePref colorMode;
  final double cardTransparency;
  final double animationSpeed;
  final bool entranceAnimations;
  final bool parallax;

  ThemeConfiguration copyWith({
    ColorModePref? colorMode,
    double? cardTransparency,
    double? animationSpeed,
    bool? entranceAnimations,
    bool? parallax,
  }) =>
      ThemeConfiguration(
        colorMode: colorMode ?? this.colorMode,
        cardTransparency: cardTransparency ?? this.cardTransparency,
        animationSpeed: animationSpeed ?? this.animationSpeed,
        entranceAnimations: entranceAnimations ?? this.entranceAnimations,
        parallax: parallax ?? this.parallax,
      );

  Map<String, Object?> toJson() => {
        'colorMode': colorMode.name,
        'cardTransparency': cardTransparency,
        'animationSpeed': animationSpeed,
        'entranceAnimations': entranceAnimations,
        'parallax': parallax,
      };

  factory ThemeConfiguration.fromJson(Map<String, dynamic> json) {
    _checkKeys(json, const ThemeConfiguration().toJson().keys);
    return ThemeConfiguration(
      colorMode: ColorModePref.values.byName(json['colorMode'] as String),
      cardTransparency: _decimal(json['cardTransparency'], 0, 1),
      animationSpeed: _decimal(json['animationSpeed'], 0, 3),
      entranceAnimations: json['entranceAnimations'] as bool,
      parallax: json['parallax'] as bool,
    );
  }
}

class PanelConfiguration {
  const PanelConfiguration({
    required this.deviceId,
    this.revision = 0,
    this.device = const DeviceConfiguration(),
    this.dashboard = const DashboardConfiguration(),
    this.theme = const ThemeConfiguration(),
  });

  static const schemaVersion = 1;
  final String deviceId;
  final int revision;
  final DeviceConfiguration device;
  final DashboardConfiguration dashboard;
  final ThemeConfiguration theme;

  PanelConfiguration copyWith({
    int? revision,
    DeviceConfiguration? device,
    DashboardConfiguration? dashboard,
    ThemeConfiguration? theme,
  }) =>
      PanelConfiguration(
        deviceId: deviceId,
        revision: revision ?? this.revision,
        device: device ?? this.device,
        dashboard: dashboard ?? this.dashboard,
        theme: theme ?? this.theme,
      );

  Map<String, Object?> toJson() => {
        'schemaVersion': schemaVersion,
        'deviceId': deviceId,
        'revision': revision,
        'device': device.toJson(),
        'dashboard': dashboard.toJson(),
        'theme': theme.toJson(),
      };

  String encode() => jsonEncode(toJson());

  factory PanelConfiguration.decode(String encoded) {
    final json = jsonDecode(encoded) as Map<String, dynamic>;
    final version = json['schemaVersion'];
    if (version is int && version > schemaVersion) {
      throw const NewerConfigurationSchema();
    }
    if (version != schemaVersion) {
      throw const FormatException('Unsupported configuration schema');
    }
    _checkKeys(json, const PanelConfiguration(deviceId: '').toJson().keys);
    final id = json['deviceId'] as String;
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,128}$').hasMatch(id)) {
      throw const FormatException('Invalid device ID');
    }
    return PanelConfiguration(
      deviceId: id,
      revision: _integer(json['revision'], 0, 1 << 52),
      device: DeviceConfiguration.fromJson(json['device'] as Map<String, dynamic>),
      dashboard: DashboardConfiguration.fromJson(json['dashboard'] as Map<String, dynamic>),
      theme: ThemeConfiguration.fromJson(json['theme'] as Map<String, dynamic>),
    );
  }

  PanelConfiguration proposeRemote(String encoded) {
    final json = jsonDecode(encoded) as Map<String, dynamic>;
    _checkKeys(json, ['schemaVersion', 'deviceId', 'baseRevision', 'theme', 'dashboard', 'clockboard'],
        required: ['schemaVersion', 'deviceId', 'baseRevision']);
    if (json['schemaVersion'] != schemaVersion ||
        json['deviceId'] != deviceId ||
        json['baseRevision'] is! int ||
        json['baseRevision'] != revision) {
      throw const FormatException('Incompatible configuration or stale revision');
    }
    return copyWith(
      theme: json.containsKey('theme')
          ? ThemeConfiguration.fromJson(json['theme'] as Map<String, dynamic>)
          : null,
      dashboard: json.containsKey('dashboard')
          ? DashboardConfiguration.fromJson(json['dashboard'] as Map<String, dynamic>)
          : null,
      device: json.containsKey('clockboard')
          ? device.copyWith(clockboard: readClockboard(json['clockboard'] as Map<String, dynamic>))
          : null,
    );
  }
}

ClockboardOptions readClockboard(Map<String, dynamic> json) {
  _checkKeys(json, const ClockboardOptions().toJson().keys);
  final weather = json['weatherEntity'] as String;
  if (weather.isNotEmpty && !RegExp(r'^weather\.[a-z0-9_]+$').hasMatch(weather)) {
    throw const FormatException('Invalid weather entity');
  }
  final colors = Map<String, int>.unmodifiable(
    (json['calendars'] as Map<String, dynamic>).map((entity, color) {
      if (!RegExp(r'^calendar\.[a-z0-9_]+$').hasMatch(entity)) {
        throw const FormatException('Invalid calendar entity');
      }
      return MapEntry(entity, _integer(color, 0xFF000000, 0xFFFFFFFF));
    }),
  );
  return ClockboardOptions(
    clockScale: _decimal(json['clockScale'], 0.6, 1.4),
    dateFormat: ClockboardDateFormat.values.byName(json['dateFormat'] as String),
    layout: ClockboardLayout.values.byName(json['layout'] as String),
    calendars: colors,
    weatherEntity: weather,
    refreshMinutes: _integer(json['refreshMinutes'], 2, 60),
    tomorrowMinute: _integer(json['tomorrowMinute'], 0, 1439),
    showTomorrowWhenEmpty: json['showTomorrowWhenEmpty'] as bool,
    nightEnabled: json['nightEnabled'] as bool,
    nightStart: _integer(json['nightStart'], 0, 1439),
    nightEnd: _integer(json['nightEnd'], 0, 1439),
    nightBrightness: _decimal(json['nightBrightness'], 0.01, 1),
    shiftPixels: _decimal(json['shiftPixels'], 0, 12),
    shiftMinutes: _integer(json['shiftMinutes'], 1, 60),
  );
}

int _integer(Object? value, int min, int max) {
  if (value is! int || value < min || value > max) {
    throw const FormatException('Invalid configuration integer');
  }
  return value;
}

double _decimal(Object? value, double min, double max) {
  if (value is! num || !value.isFinite || value < min || value > max) {
    throw const FormatException('Invalid configuration number');
  }
  return value.toDouble();
}

void _checkKeys(
  Map<String, dynamic> json,
  Iterable<String> allowed, {
  Iterable<String>? required,
}) {
  if (json.keys.any((key) => !allowed.contains(key)) ||
      (required ?? allowed).any((key) => !json.containsKey(key))) {
    throw const FormatException('Unknown or missing configuration field');
  }
}
