import 'dart:convert';

enum ClockboardDateFormat { long, compact, numeric }

enum ClockboardLayout { split, stacked }

class ClockboardOptions {
  const ClockboardOptions({
    this.clockScale = 1,
    this.dateFormat = ClockboardDateFormat.long,
    this.layout = ClockboardLayout.split,
    this.calendars = const {
      'calendar.privat': 0xFF5E9BFF,
      'calendar.arbeit': 0xFFBF5AF2,
      'calendar.abfallkalender': 0xFF65C466,
    },
    this.weatherEntity = 'weather.forecast_home',
    this.refreshMinutes = 5,
    this.tomorrowMinute = 20 * 60,
    this.showTomorrowWhenEmpty = false,
    this.nightEnabled = true,
    this.nightStart = 22 * 60,
    this.nightEnd = 7 * 60,
    this.nightBrightness = 0.1,
    this.shiftPixels = 4,
    this.shiftMinutes = 5,
  });

  final double clockScale;
  final ClockboardDateFormat dateFormat;
  final ClockboardLayout layout;
  final Map<String, int> calendars;
  final String weatherEntity;
  final int refreshMinutes;
  final int tomorrowMinute;
  final bool showTomorrowWhenEmpty;
  final bool nightEnabled;
  final int nightStart;
  final int nightEnd;
  final double nightBrightness;
  final double shiftPixels;
  final int shiftMinutes;

  bool isNight(DateTime now) {
    if (!nightEnabled || nightStart == nightEnd) return false;
    final minute = now.hour * 60 + now.minute;
    return nightStart < nightEnd
        ? minute >= nightStart && minute < nightEnd
        : minute >= nightStart || minute < nightEnd;
  }

  ClockboardOptions copyWith({
    double? clockScale,
    ClockboardDateFormat? dateFormat,
    ClockboardLayout? layout,
    Map<String, int>? calendars,
    String? weatherEntity,
    int? refreshMinutes,
    int? tomorrowMinute,
    bool? showTomorrowWhenEmpty,
    bool? nightEnabled,
    int? nightStart,
    int? nightEnd,
    double? nightBrightness,
    double? shiftPixels,
    int? shiftMinutes,
  }) =>
      ClockboardOptions(
        clockScale: clockScale ?? this.clockScale,
        dateFormat: dateFormat ?? this.dateFormat,
        layout: layout ?? this.layout,
        calendars: calendars ?? this.calendars,
        weatherEntity: weatherEntity ?? this.weatherEntity,
        refreshMinutes: refreshMinutes ?? this.refreshMinutes,
        tomorrowMinute: tomorrowMinute ?? this.tomorrowMinute,
        showTomorrowWhenEmpty: showTomorrowWhenEmpty ?? this.showTomorrowWhenEmpty,
        nightEnabled: nightEnabled ?? this.nightEnabled,
        nightStart: nightStart ?? this.nightStart,
        nightEnd: nightEnd ?? this.nightEnd,
        nightBrightness: nightBrightness ?? this.nightBrightness,
        shiftPixels: shiftPixels ?? this.shiftPixels,
        shiftMinutes: shiftMinutes ?? this.shiftMinutes,
      );

  String encode() => jsonEncode(toJson());

  Map<String, Object?> toJson() => {
        'clockScale': clockScale,
        'dateFormat': dateFormat.name,
        'layout': layout.name,
        'calendars': calendars,
        'weatherEntity': weatherEntity,
        'refreshMinutes': refreshMinutes,
        'tomorrowMinute': tomorrowMinute,
        'showTomorrowWhenEmpty': showTomorrowWhenEmpty,
        'nightEnabled': nightEnabled,
        'nightStart': nightStart,
        'nightEnd': nightEnd,
        'nightBrightness': nightBrightness,
        'shiftPixels': shiftPixels,
        'shiftMinutes': shiftMinutes,
      };

  static ClockboardOptions decode(String? value) {
    const defaults = ClockboardOptions();
    if (value == null) return defaults;
    try {
      final data = jsonDecode(value) as Map<String, dynamic>;
      double decimal(String key, double fallback, double min, double max) =>
          ((data[key] as num?)?.toDouble() ?? fallback).clamp(min, max);
      int integer(String key, int fallback, int min, int max) =>
          (data[key] as int? ?? fallback).clamp(min, max);
      return defaults.copyWith(
        clockScale: decimal('clockScale', defaults.clockScale, 0.6, 1.4),
        dateFormat: ClockboardDateFormat.values.byName(
          data['dateFormat'] as String? ?? defaults.dateFormat.name,
        ),
        layout: ClockboardLayout.values.byName(
          data['layout'] as String? ?? defaults.layout.name,
        ),
        calendars: (data['calendars'] as Map<String, dynamic>?)?.cast<String, int>(),
        weatherEntity: data['weatherEntity'] as String?,
        refreshMinutes: integer('refreshMinutes', defaults.refreshMinutes, 2, 60),
        tomorrowMinute: integer('tomorrowMinute', defaults.tomorrowMinute, 0, 1439),
        showTomorrowWhenEmpty: data['showTomorrowWhenEmpty'] as bool?,
        nightEnabled: data['nightEnabled'] as bool?,
        nightStart: integer('nightStart', defaults.nightStart, 0, 1439),
        nightEnd: integer('nightEnd', defaults.nightEnd, 0, 1439),
        nightBrightness: decimal('nightBrightness', defaults.nightBrightness, 0.01, 1),
        shiftPixels: decimal('shiftPixels', defaults.shiftPixels, 0, 12),
        shiftMinutes: integer('shiftMinutes', defaults.shiftMinutes, 1, 60),
      );
    } catch (_) {
      return defaults;
    }
  }
}
