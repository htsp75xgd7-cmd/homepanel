import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/clockboard_options.dart';
import '../../theme/koti_theme.dart';
import '../clockboard_screen.dart';

class ClockboardSettingsPage extends StatefulWidget {
  const ClockboardSettingsPage({super.key});

  @override
  State<ClockboardSettingsPage> createState() => _ClockboardSettingsPageState();
}

class _ClockboardSettingsPageState extends State<ClockboardSettingsPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _weather;
  late final TextEditingController _calendars;
  late ClockboardOptions _draft;
  late int _timeout;

  @override
  void initState() {
    super.initState();
    final theme = context.read<ThemeController>();
    _draft = theme.clockboard;
    _timeout = theme.screensaverTimeoutMinutes;
    _weather = TextEditingController(text: _draft.weatherEntity);
    _calendars = TextEditingController(
      text: _draft.calendars.entries
          .map((entry) => '${entry.key}=#${(entry.value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}')
          .join('\n'),
    );
  }

  @override
  void dispose() {
    _weather.dispose();
    _calendars.dispose();
    super.dispose();
  }

  Map<String, int>? _parseCalendars(String value) {
    final result = <String, int>{};
    final pattern = RegExp(r'^\s*(calendar\.[a-z0-9_]+)\s*=\s*#([a-fA-F0-9]{6})\s*$');
    for (final line in value.split('\n')) {
      if (line.trim().isEmpty) continue;
      final match = pattern.firstMatch(line);
      if (match == null || result.containsKey(match[1])) return null;
      result[match[1]!] = 0xFF000000 | int.parse(match[2]!, radix: 16);
    }
    return result;
  }

  ClockboardOptions _options() => _draft.copyWith(
        calendars: _parseCalendars(_calendars.text),
        weatherEntity: _weather.text.trim(),
      );

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final theme = context.read<ThemeController>();
    try {
      await theme.setClockboard(_options(), timeoutMinutes: _timeout);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Clockboard-Einstellungen konnten nicht gespeichert werden.'),
        ));
      }
    }
  }

  void _preview() {
    if (!_form.currentState!.validate()) return;
    final options = _options();
    final theme = context.read<ThemeController>();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => ClockboardScreen(
        options: options,
        showClock: theme.screensaverShowClock,
        showWeather: theme.screensaverShowWeather,
        onDismiss: () => Navigator.of(context).pop(),
      ),
    ));
  }

  Widget _time(String label, int minute, ValueChanged<int> update) {
    final value = TimeOfDay(hour: minute ~/ 60, minute: minute % 60);
    return ListTile(
      title: Text(label),
      trailing: Text(
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}',
      ),
      onTap: () async {
        final selected = await showTimePicker(
          context: context,
          initialTime: value,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
        );
        if (mounted && selected != null) {
          setState(() => update(selected.hour * 60 + selected.minute));
        }
      },
    );
  }

  Widget _slider(
    String title,
    String label,
    double value,
    double min,
    double max,
    int divisions,
    ValueChanged<double> change,
  ) =>
      ListTile(
        title: Text('$title · $label'),
        subtitle: Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          label: label,
          onChanged: (value) => setState(() => change(value)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final timeouts = {0, 1, 2, 5, 10, 15, 20, 30, 60, _timeout}.toList()..sort();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Clockboard'),
        actions: [TextButton(onPressed: _save, child: const Text('Speichern'))],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              title: const Text('Bildschirmschoner'),
              trailing: DropdownButton<int>(
                value: _timeout,
                items: [
                  for (final minutes in timeouts)
                    DropdownMenuItem(value: minutes,
                      child: Text(minutes == 0 ? 'Aus' : 'Nach $minutes Min.')),
                ],
                onChanged: (value) => setState(() => _timeout = value ?? 0),
              ),
            ),
            _slider('Uhrgröße', '${(_draft.clockScale * 100).round()} %',
                _draft.clockScale, 0.6, 1.4, 8,
                (value) => _draft = _draft.copyWith(clockScale: value)),
            ListTile(
              title: const Text('Datumsformat'),
              trailing: DropdownButton<ClockboardDateFormat>(
                value: _draft.dateFormat,
                items: const [
                  DropdownMenuItem(value: ClockboardDateFormat.long, child: Text('Montag, 1. Januar')),
                  DropdownMenuItem(value: ClockboardDateFormat.compact, child: Text('1. Januar')),
                  DropdownMenuItem(value: ClockboardDateFormat.numeric, child: Text('01.01.2026')),
                ],
                onChanged: (value) => setState(() => _draft = _draft.copyWith(dateFormat: value)),
              ),
            ),
            ListTile(
              title: const Text('Layout'),
              trailing: DropdownButton<ClockboardLayout>(
                value: _draft.layout,
                items: const [
                  DropdownMenuItem(value: ClockboardLayout.split, child: Text('Nebeneinander')),
                  DropdownMenuItem(value: ClockboardLayout.stacked, child: Text('Untereinander')),
                ],
                onChanged: (value) => setState(() => _draft = _draft.copyWith(layout: value)),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _weather,
              decoration: const InputDecoration(labelText: 'Wetter-Entität'),
              validator: (value) => value == null || value.trim().isEmpty ||
                      RegExp(r'^weather\.[a-z0-9_]+$').hasMatch(value.trim())
                  ? null : 'Eine Home-Assistant-Wetter-Entität eingeben.',
            ),
            TextFormField(
              controller: _calendars,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Kalender und Farben',
                helperText: 'Eine Zeile pro Kalender: calendar.name=#RRGGBB',
              ),
              validator: (value) => _parseCalendars(value ?? '') == null
                  ? 'Entitätsnamen und eindeutige Einträge prüfen.'
                  : null,
            ),
            _slider('Kalender aktualisieren', '${_draft.refreshMinutes} Min.',
                _draft.refreshMinutes.toDouble(), 2, 60, 58,
                (value) => _draft = _draft.copyWith(refreshMinutes: value.round())),
            _time('Morgenansicht ab', _draft.tomorrowMinute,
                (value) => _draft = _draft.copyWith(tomorrowMinute: value)),
            SwitchListTile(
              title: const Text('Morgen zeigen, wenn heute leer ist'),
              value: _draft.showTomorrowWhenEmpty,
              onChanged: (value) => setState(() =>
                  _draft = _draft.copyWith(showTomorrowWhenEmpty: value)),
            ),
            SwitchListTile(
              title: const Text('Nachtmodus'),
              value: _draft.nightEnabled,
              onChanged: (value) => setState(() =>
                  _draft = _draft.copyWith(nightEnabled: value)),
            ),
            if (_draft.nightEnabled) ...[
              _time('Nachtmodus ab', _draft.nightStart,
                  (value) => _draft = _draft.copyWith(nightStart: value)),
              _time('Nachtmodus bis', _draft.nightEnd,
                  (value) => _draft = _draft.copyWith(nightEnd: value)),
              _slider('Nachthelligkeit', '${(_draft.nightBrightness * 100).round()} %',
                  _draft.nightBrightness, 0.01, 1, 99,
                  (value) => _draft = _draft.copyWith(nightBrightness: value)),
            ],
            _slider('Pixelversatz', '${_draft.shiftPixels.round()} dp',
                _draft.shiftPixels, 0, 12, 12,
                (value) => _draft = _draft.copyWith(shiftPixels: value)),
            _slider('Versatzintervall', '${_draft.shiftMinutes} Min.',
                _draft.shiftMinutes.toDouble(), 1, 60, 59,
                (value) => _draft = _draft.copyWith(shiftMinutes: value.round())),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _preview, child: const Text('Vorschau')),
          ],
        ),
      ),
    );
  }
}
