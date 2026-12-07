import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:screen_brightness/screen_brightness.dart';

import '../api/clockboard_agenda.dart';
import '../models/clockboard_options.dart';
import '../store/state_store.dart';
import '../widgets/entity_watcher.dart';
import '../widgets/koti_icon.dart';
import '../widgets/weather_widget.dart';

class ClockboardScreen extends StatefulWidget {
  const ClockboardScreen({
    super.key,
    required this.options,
    required this.onDismiss,
    this.showClock = true,
    this.showWeather = true,
  });

  final ClockboardOptions options;
  final VoidCallback onDismiss;
  final bool showClock;
  final bool showWeather;

  @override
  State<ClockboardScreen> createState() => _ClockboardScreenState();
}

class _ClockboardScreenState extends State<ClockboardScreen>
    with WidgetsBindingObserver {
  static Future<void> _brightnessQueue = Future<void>.value();
  static const _shifts = [
    Offset.zero, Offset(1, 0), Offset(1, 1), Offset(0, 1),
    Offset(-1, 1), Offset(-1, 0), Offset(-1, -1), Offset(0, -1), Offset(1, -1),
  ];

  DateTime _now = DateTime.now();
  DateTime _nextRefresh = DateTime.now();
  final DateTime _entered = DateTime.now();
  Timer? _timer;
  ClockboardAgenda? _agenda;
  List<ClockboardEvent>? _events;
  bool _stale = false;
  bool _refreshing = false;
  int _agendaGeneration = 0;
  bool _active = true;
  double? _oldBrightness;
  double? _requestedBrightness;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final store = context.read<StateStore?>();
    if (store != null) {
      _agenda = ClockboardAgenda(store.rest);
      _events = _agenda!.cached(widget.options.calendars.keys);
      _stale = _events != null;
    }
    _tick();
  }

  @override
  void didUpdateWidget(covariant ClockboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldOptions = oldWidget.options;
    final options = widget.options;
    final oldCalendars = oldOptions.calendars.keys.toSet();
    final calendars = options.calendars.keys.toSet();
    if (!setEquals(oldCalendars, calendars)) {
      _agendaGeneration++;
      _refreshing = false;
      _events = _agenda?.cached(calendars);
      _stale = _events != null;
      _nextRefresh = DateTime.now();
    } else if (oldOptions.refreshMinutes != options.refreshMinutes) {
      _nextRefresh = DateTime.now();
    }
    if (oldOptions != options) _tick();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (_active) {
      _tick();
    } else {
      _timer?.cancel();
      _applyBrightness(null);
    }
  }

  void _tick() {
    _timer?.cancel();
    if (!_active || !mounted) return;
    final now = DateTime.now();
    _now = now;
    _applyBrightness(widget.options.isNight(now) ? widget.options.nightBrightness : null);
    if (!now.isBefore(_nextRefresh)) unawaited(_refresh(now));
    setState(() {});
    final milliseconds = 60000 - now.second * 1000 - now.millisecond;
    _timer = Timer(Duration(milliseconds: milliseconds), _tick);
  }

  Future<void> _refresh(DateTime now) async {
    final agenda = _agenda;
    final calendars = widget.options.calendars.keys;
    if (_refreshing || agenda == null || calendars.isEmpty) return;
    final generation = _agendaGeneration;
    _refreshing = true;
    _nextRefresh = DateTime(now.year, now.month, now.day, now.hour, now.minute)
        .add(Duration(minutes: widget.options.refreshMinutes));
    try {
      final result = await agenda.refresh(calendars, now);
      if (mounted && generation == _agendaGeneration) {
        setState(() {
          _events = result;
          _stale = false;
        });
      }
    } catch (_) {
      if (mounted && generation == _agendaGeneration) {
        setState(() => _stale = true);
      }
    } finally {
      if (generation == _agendaGeneration) _refreshing = false;
    }
  }

  void _applyBrightness(double? value) {
    if (_requestedBrightness == value) return;
    _requestedBrightness = value;
    _brightnessQueue = _brightnessQueue.then((_) async {
      final brightness = ScreenBrightness();
      try {
        if (value == null) {
          final previous = _oldBrightness;
          if (previous != null) {
            await brightness.setApplicationScreenBrightness(previous);
            _oldBrightness = null;
          }
        } else if (mounted && _requestedBrightness == value) {
          _oldBrightness ??= await brightness.application;
          if (mounted && _requestedBrightness == value) {
            await brightness.setApplicationScreenBrightness(value);
          }
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _applyBrightness(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.options;
    final night = options.isNight(_now);
    final primary = night ? const Color(0xFFFF4949) : Colors.white;
    final secondary = primary.withValues(alpha: 0.72);
    final stepped = (_now.difference(_entered).inMinutes ~/ options.shiftMinutes)
        .clamp(0, 1 << 30);
    final shift = _shifts[stepped % _shifts.length] * options.shiftPixels;
    final selected = ClockboardDay.select(
      _events ?? const [],
      _now,
      tomorrowMinute: options.tomorrowMinute,
      showTomorrowWhenEmpty: options.showTomorrowWhenEmpty,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onDismiss,
      child: ColoredBox(
        color: Colors.black,
        child: SafeArea(
          minimum: EdgeInsets.all(options.shiftPixels + 20),
          child: Transform.translate(
            offset: shift,
            child: LayoutBuilder(
              builder: (context, bounds) {
                final split = bounds.maxWidth >= 670 &&
                    options.layout == ClockboardLayout.split && widget.showClock;
                final clock = Align(
                  alignment: split ? Alignment.centerLeft : Alignment.center,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: split ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                      children: [
                        Text(
                          _formatDate(_now, options.dateFormat),
                          style: TextStyle(color: secondary, fontSize: 26),
                        ),
                        Text(
                          _formatTime(_now),
                          style: TextStyle(
                            fontFamily: 'Hanken Grotesk',
                            fontWeight: FontWeight.w500,
                            fontSize: 140 * options.clockScale,
                            height: 1.05,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
                final details = Column(
                  children: [
                    if (widget.showWeather && options.weatherEntity.isNotEmpty &&
                        _agenda != null)
                      _WeatherLine(id: options.weatherEntity, color: primary),
                    if (widget.showWeather) const SizedBox(height: 12),
                    Expanded(
                      child: _AgendaView(
                        day: selected,
                        primary: primary,
                        secondary: secondary,
                        colors: options.calendars,
                        stale: _stale,
                        emptyMessage: options.calendars.isEmpty
                            ? 'Keine Kalender ausgewählt'
                            : _events == null
                                ? (_stale || _agenda == null
                                    ? 'Kalender nicht verfügbar'
                                    : 'Kalender wird geladen …')
                                : 'Keine Termine',
                        today: _now.day == selected.date.day,
                        night: night,
                      ),
                    ),
                  ],
                );
                if (!widget.showClock) return details;
                return split
                    ? Row(
                        children: [
                          Expanded(flex: 6, child: clock),
                          const SizedBox(width: 28),
                          Expanded(flex: 5, child: details),
                        ],
                      )
                    : Column(
                        children: [
                          Expanded(flex: 2, child: clock),
                          const SizedBox(height: 12),
                          Expanded(flex: 3, child: details),
                        ],
                      );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _WeatherLine extends StatelessWidget {
  const _WeatherLine({required this.id, required this.color});

  final String id;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return EntityWatcher(
      entityIds: [id],
      builder: (context, states) {
        final weather = states[id];
        final temperature = weather?.attrDouble('temperature');
        final state = weather?.state;
        if (state == null || state == 'unknown' || state == 'unavailable') {
          return Text('Wetter nicht verfügbar', style: TextStyle(color: color));
        }
        final condition = const {
          'sunny': 'Sonnig',
          'clear-night': 'Klar',
          'cloudy': 'Bewölkt',
          'partlycloudy': 'Teils bewölkt',
          'rainy': 'Regen',
          'pouring': 'Starkregen',
          'snowy': 'Schnee',
          'snowy-rainy': 'Schneeregen',
          'fog': 'Nebel',
          'hail': 'Hagel',
          'lightning': 'Gewitter',
          'lightning-rainy': 'Gewitterregen',
          'windy': 'Windig',
          'windy-variant': 'Windig',
          'exceptional': 'Unwetter',
        }[state] ?? state;
        final unit = weather?.attributes['temperature_unit'] ?? '°';
        return Row(
          children: [
            KotiIcon(weatherIconFor(state), size: 32, color: color),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                temperature == null
                    ? condition
                    : '${temperature.toStringAsFixed(0)} $unit · $condition',
                style: TextStyle(color: color, fontSize: 23),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AgendaView extends StatelessWidget {
  const _AgendaView({
    required this.day,
    required this.primary,
    required this.secondary,
    required this.colors,
    required this.stale,
    required this.emptyMessage,
    required this.today,
    required this.night,
  });

  final ClockboardDay day;
  final Color primary;
  final Color secondary;
  final Map<String, int> colors;
  final bool stale;
  final String emptyMessage;
  final bool today;
  final bool night;

  @override
  Widget build(BuildContext context) {
    final events = day.events;
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: events.isEmpty ? 2 : events.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '${today ? 'Heute' : 'Morgen'}${stale ? ' · Stand offline' : ''}',
              style: TextStyle(color: primary, fontSize: 22),
            ),
          );
        }
        if (events.isEmpty) {
          return Text(emptyMessage, style: TextStyle(color: secondary, fontSize: 16));
        }
        final event = events[index - 1];
        final marker = night ? primary : Color(colors[event.calendar] ?? 0xFFFFFFFF);
        final tomorrow = DateTime(day.date.year, day.date.month, day.date.day + 1);
        final start = event.start.isBefore(day.date) ? '00:00' : _formatTime(event.start);
        final end = event.end.isBefore(tomorrow) ? _formatTime(event.end) : '24:00';
        return Padding(
          padding: const EdgeInsets.only(bottom: 11),
          child: Row(
            children: [
              Container(width: 4, height: 30, color: marker),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.title,
                        style: TextStyle(color: primary, fontSize: 18),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(event.allDay ? 'Ganztägig' : '$start–$end',
                        style: TextStyle(color: secondary, fontSize: 15)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

String _two(int value) => value.toString().padLeft(2, '0');

String _formatTime(DateTime value) => '${_two(value.hour)}:${_two(value.minute)}';

String _formatDate(DateTime value, ClockboardDateFormat format) {
  const days = [
    'Montag', 'Dienstag', 'Mittwoch', 'Donnerstag', 'Freitag', 'Samstag', 'Sonntag',
  ];
  const months = [
    'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni',
    'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember',
  ];
  return switch (format) {
    ClockboardDateFormat.long =>
      '${days[value.weekday - 1]}, ${value.day}. ${months[value.month - 1]}',
    ClockboardDateFormat.compact => '${value.day}. ${months[value.month - 1]}',
    ClockboardDateFormat.numeric => '${_two(value.day)}.${_two(value.month)}.${value.year}',
  };
}
