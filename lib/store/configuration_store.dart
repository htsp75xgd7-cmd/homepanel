import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/panel_configuration.dart';

abstract interface class ConfigurationStorage {
  Future<String?> readCurrent();
  Future<String?> readPrevious();
  Future<void> write({required String current, required String previous});
}

class FileConfigurationStorage implements ConfigurationStorage {
  FileConfigurationStorage({Future<Directory> Function()? directory})
      : _directory = directory ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _directory;

  Future<File> _file(String name) async => File('${(await _directory()).path}/$name');

  Future<String?> _read(String name) async {
    final file = await _file(name);
    return await file.exists() ? file.readAsString() : null;
  }

  @override
  Future<String?> readCurrent() => _read('homepanel-config.json');

  @override
  Future<String?> readPrevious() => _read('homepanel-config.previous.json');

  @override
  Future<void> write({required String current, required String previous}) async {
    await _replace('homepanel-config.previous.json', previous);
    await _replace('homepanel-config.json', current);
  }

  Future<void> _replace(String name, String content) async {
    final file = await _file(name);
    final staging = File('${file.path}.tmp');
    await staging.writeAsString(content, flush: true);
    await staging.rename(file.path);
  }
}

class ConfigurationStore extends ChangeNotifier {
  ConfigurationStore({ConfigurationStorage? storage})
      : _storage = storage ?? FileConfigurationStorage();

  final ConfigurationStorage _storage;
  PanelConfiguration _current = const PanelConfiguration(deviceId: '');
  PanelConfiguration get current => _current;
  Future<void> _pending = Future<void>.value();
  bool _disposed = false;
  bool _readOnly = false;

  Future<void> load(PanelConfiguration legacy) async {
    final migration = PanelConfiguration.decode(legacy.encode());
    final applied = await _read(_storage.readCurrent, migration.deviceId);
    final previous = applied == null
        ? await _read(_storage.readPrevious, migration.deviceId)
        : null;
    final preferred = applied ?? previous ?? migration;
    if (applied == null && !_readOnly) {
      try {
        await _storage.write(current: preferred.encode(), previous: preferred.encode());
      } on IOException {
        // Settings remain usable from the validated snapshot while storage is unavailable.
      }
    }
    _publish(preferred);
  }

  Future<PanelConfiguration?> _read(
    Future<String?> Function() reader,
    String deviceId,
  ) async {
    try {
      final raw = await reader();
      if (raw == null) return null;
      final decoded = PanelConfiguration.decode(raw);
      return decoded.deviceId == deviceId ? decoded : null;
    } on NewerConfigurationSchema {
      _readOnly = true;
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> updateLocal(PanelConfiguration Function(PanelConfiguration) change) =>
      _enqueue((snapshot) => change(snapshot));

  Future<void> applyRemote(String proposal) =>
      _enqueue((snapshot) => snapshot.proposeRemote(proposal));

  Future<void> resetToDefaults() => _enqueue(
        (snapshot) => PanelConfiguration(deviceId: snapshot.deviceId),
        discardPrevious: true,
      );

  Future<void> _enqueue(
    PanelConfiguration Function(PanelConfiguration) change, {
    bool discardPrevious = false,
  }) {
    final operation = _pending.then((_) async {
      if (_readOnly) throw const NewerConfigurationSchema();
      final initial = _current;
      final candidate = change(initial).copyWith(revision: initial.revision);
      if (candidate.deviceId != initial.deviceId) {
        throw const FormatException('Device ID cannot be changed');
      }
      if (!discardPrevious && candidate.encode() == initial.encode()) return;
      final validated = PanelConfiguration.decode(
        candidate.copyWith(revision: initial.revision + 1).encode(),
      );
      await _storage.write(
        current: validated.encode(),
        previous: discardPrevious ? validated.encode() : initial.encode(),
      );
      _publish(validated);
    });
    _pending = operation.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return operation;
  }

  void _publish(PanelConfiguration snapshot) {
    _current = snapshot;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
