import 'ha_rest_client.dart';

class ClockboardEvent {
  const ClockboardEvent({
    required this.calendar,
    required this.title,
    required this.start,
    required this.end,
    required this.allDay,
  });

  final String calendar;
  final String title;
  final DateTime start;
  final DateTime end;
  final bool allDay;

  static ClockboardEvent? parse(String calendar, Object? value) {
    if (value is! Map) return null;
    final startText = value['start'];
    final endText = value['end'];
    if (startText is! String || endText is! String) return null;
    final start = DateTime.tryParse(startText)?.toLocal();
    final end = DateTime.tryParse(endText)?.toLocal();
    if (start == null || end == null || end.isBefore(start)) return null;
    final summary = value['summary'];
    return ClockboardEvent(
      calendar: calendar,
      title: summary is String && summary.trim().isNotEmpty ? summary : 'Termin',
      start: start,
      end: end,
      allDay: RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(startText),
    );
  }
}

class ClockboardDay {
  const ClockboardDay(this.date, this.events);

  final DateTime date;
  final List<ClockboardEvent> events;

  static ClockboardDay select(
    List<ClockboardEvent> events,
    DateTime now, {
    required int tomorrowMinute,
    required bool showTomorrowWhenEmpty,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    List<ClockboardEvent> forDay(DateTime from, DateTime until) => events
        .where((event) =>
            event.start.isBefore(until) &&
            event.end.isAfter(from) &&
            event.end.isAfter(now))
        .toList()
      ..sort((first, second) => first.start.compareTo(second.start));

    final todaysEvents = forDay(today, tomorrow);
    if (now.hour * 60 + now.minute < tomorrowMinute &&
        (!showTomorrowWhenEmpty || todaysEvents.isNotEmpty)) {
      return ClockboardDay(today, todaysEvents);
    }
    return ClockboardDay(
      tomorrow,
      forDay(tomorrow, DateTime(now.year, now.month, now.day + 2)),
    );
  }
}

class ClockboardAgenda {
  ClockboardAgenda(this.client);

  final HaRestClient client;
  static final _cache = Expando<Map<String, List<ClockboardEvent>>>();

  String _key(Iterable<String> calendars) => (calendars.toList()..sort()).join(',');

  List<ClockboardEvent>? cached(Iterable<String> calendars) =>
      _cache[client]?[_key(calendars)];

  Future<List<ClockboardEvent>> refresh(Iterable<String> calendars, DateTime now) async {
    if (calendars.isEmpty) return const [];
    final from = DateTime(now.year, now.month, now.day);
    final until = DateTime(now.year, now.month, now.day + 2);
    final result = await client.callServiceForResponse(
      'calendar',
      'get_events',
      data: {
        'entity_id': calendars.toList(),
        'start_date_time': from.toUtc().toIso8601String(),
        'end_date_time': until.toUtc().toIso8601String(),
      },
    ).timeout(const Duration(seconds: 15));
    final events = <ClockboardEvent>[];
    for (final calendar in calendars) {
      final entry = result[calendar];
      if (entry is! Map || entry['events'] is! List) {
        throw const FormatException('Incomplete calendar response');
      }
      for (final raw in entry['events'] as List) {
        final event = ClockboardEvent.parse(calendar, raw);
        if (event != null) events.add(event);
      }
    }
    final snapshot = List<ClockboardEvent>.unmodifiable(events);
    _cache[client] = {_key(calendars): snapshot};
    return snapshot;
  }
}
