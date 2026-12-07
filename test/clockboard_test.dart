import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koti/api/clockboard_agenda.dart';
import 'package:koti/models/clockboard_options.dart';
import 'package:koti/screens/clockboard_screen.dart';

ClockboardEvent _event(String title, String start, String end) =>
    ClockboardEvent.parse('calendar.privat', {
      'summary': title,
      'start': start,
      'end': end,
    })!;

void main() {
  test('night schedule crosses midnight and uses an exclusive end', () {
    const options = ClockboardOptions();
    expect(options.isNight(DateTime(2026, 12, 7, 21, 59)), isFalse);
    expect(options.isNight(DateTime(2026, 12, 7, 22)), isTrue);
    expect(options.isNight(DateTime(2026, 12, 8, 6, 59)), isTrue);
    expect(options.isNight(DateTime(2026, 12, 8, 7)), isFalse);
  });

  test('filters completed events and keeps multi-day all-day events', () {
    final events = [
      _event('Late', '2026-12-07T18:00', '2026-12-07T19:00'),
      _event('Completed', '2026-12-07T08:00', '2026-12-07T09:00'),
      _event('Trip', '2026-12-06', '2026-12-09'),
      _event('Tomorrow', '2026-12-08T10:00', '2026-12-08T11:00'),
    ];
    ClockboardDay at(int hour) => ClockboardDay.select(events,
          DateTime(2026, 12, 7, hour),
          tomorrowMinute: 20 * 60, showTomorrowWhenEmpty: false);
    expect(at(12).events.map((event) => event.title), ['Trip', 'Late']);
    expect(at(20).date, DateTime(2026, 12, 8));
    expect(at(20).events.map((event) => event.title), ['Trip', 'Tomorrow']);
    expect(events[2].allDay, isTrue);
    final afterTrip = ClockboardDay.select(events, DateTime(2026, 12, 9),
        tomorrowMinute: 1200, showTomorrowWhenEmpty: false);
    expect(afterTrip.events, isEmpty);
  });

  test('respects timed event UTC offsets and persists settings', () {
    final event = _event('Call', '2026-12-07T12:00:00+01:00', '2026-12-07T13:00:00+01:00');
    expect(event.start.toUtc(), DateTime.utc(2026, 12, 7, 11));
    expect(event.allDay, isFalse);
    final settings = ClockboardOptions.decode(
      const ClockboardOptions().copyWith(calendars: {}, nightBrightness: 0.3).encode(),
    );
    expect(settings.calendars, isEmpty);
    expect(settings.nightBrightness, 0.3);
  });

  testWidgets('fits the reference viewport and dismisses on touch', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var dismissed = false;
    await tester.pumpWidget(MaterialApp(
      home: ClockboardScreen(
        options: const ClockboardOptions(nightEnabled: false),
        onDismiss: () => dismissed = true,
      ),
    ));
    expect(find.textContaining(RegExp(r'^\d{2}:\d{2}$')), findsOneWidget);
    expect(find.text('Kalender nicht verfügbar'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(240, 240));
    expect(dismissed, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
