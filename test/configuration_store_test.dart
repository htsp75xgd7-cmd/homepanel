import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:koti/models/clockboard_options.dart';
import 'package:koti/models/panel_configuration.dart';
import 'package:koti/store/configuration_store.dart';

class _FailingStorage implements ConfigurationStorage {
  String? latest;
  String? previous;

  @override
  Future<String?> readCurrent() async => latest;

  @override
  Future<String?> readPrevious() async => previous;

  @override
  Future<void> write({required String current, required String previous}) async {
    if (PanelConfiguration.decode(current).device.timeoutMinutes == 99) {
      throw const FileSystemException('Write failed');
    }
    latest = current;
    this.previous = previous;
  }
}

void main() {
  const legacy = PanelConfiguration(
    deviceId: 'mb1001',
    device: DeviceConfiguration(timeoutMinutes: 5),
  );

  test('recovers last-known-good after invalid current JSON', () async {
    final directory = await Directory.systemTemp.createTemp('homepanel-config-test');
    addTearDown(() => directory.delete(recursive: true));
    final storage = FileConfigurationStorage(directory: () async => directory);
    final first = ConfigurationStore(storage: storage);
    await first.load(legacy);
    await first.updateLocal((snapshot) =>
        snapshot.copyWith(device: snapshot.device.copyWith(timeoutMinutes: 10)));
    final persisted = PanelConfiguration.decode((await storage.readCurrent())!);
    expect(persisted.device.timeoutMinutes, 10);
    final currentFile = File('${directory.path}/homepanel-config.json');
    await currentFile.writeAsString('{broken');
    final restarted = ConfigurationStore(storage: storage);
    await restarted.load(legacy.copyWith(device: const DeviceConfiguration()));
    expect(restarted.current.device.timeoutMinutes, 5);
    expect(restarted.current.deviceId, 'mb1001');
    expect((await storage.readCurrent()), restarted.current.encode());
    first.dispose();
    restarted.dispose();
  });

  test('queues local edits and never publishes a failed write', () async {
    final storage = _FailingStorage();
    final store = ConfigurationStore(storage: storage);
    addTearDown(store.dispose);
    await store.load(legacy);
    var notifications = 0;
    store.addListener(() => notifications++);
    final failed = store.updateLocal((snapshot) =>
        snapshot.copyWith(device: snapshot.device.copyWith(timeoutMinutes: 99)));
    final success = store.updateLocal((snapshot) => snapshot.copyWith(
        device: snapshot.device.copyWith(timeoutMinutes: snapshot.device.timeoutMinutes + 1)));
    await expectLater(failed, throwsA(isA<FileSystemException>()));
    await success;
    expect(store.current.device.timeoutMinutes, 6);
    expect(store.current.revision, 1);
    expect(notifications, 1);
  });

  test('rejects invalid, stale, cross-device and security-sensitive imports', () async {
    final store = ConfigurationStore(storage: _FailingStorage());
    addTearDown(store.dispose);
    await store.load(legacy);
    final proposal = <String, Object?>{
      'schemaVersion': 1,
      'deviceId': 'mb1001',
      'baseRevision': 0,
    };
    for (final fields in [
      {'baseRevision': 1},
      {'schemaVersion': 2},
      {'deviceId': 'other-tablet'},
      {'device': {'cameraMotionEnabled': true}},
      {'clockboard': {...const ClockboardOptions().toJson(), 'refreshMinutes': 0}},
    ]) {
      await expectLater(
        store.applyRemote(jsonEncode({...proposal, ...fields})),
        throwsA(isA<FormatException>()),
      );
    }
    expect(store.current.revision, 0);
    await store.applyRemote(jsonEncode({
      ...proposal,
      'clockboard': const ClockboardOptions(weatherEntity: 'weather.panel').toJson(),
    }));
    expect(store.current.device.clockboard.weatherEntity, 'weather.panel');
    expect(store.current.device.cameraMotionEnabled, isFalse);
    expect(store.current.device.timeoutMinutes, 5);
    expect(store.current.revision, 1);
    await expectLater(store.applyRemote(jsonEncode(proposal)), throwsA(isA<FormatException>()));
  });

  test('a newer on-disk schema is preserved during downgrade', () async {
    final storage = _FailingStorage()
      ..latest = jsonEncode({...legacy.toJson(), 'schemaVersion': 2})
      ..previous = legacy.encode();
    final newerDocument = storage.latest;
    final store = ConfigurationStore(storage: storage);
    addTearDown(store.dispose);
    await store.load(legacy);
    expect(store.current.device.timeoutMinutes, 5);
    await expectLater(store.resetToDefaults(), throwsA(isA<NewerConfigurationSchema>()));
    expect(storage.latest, newerDocument);
  });

  test('reset retains device identity and replaces the recovery snapshot', () async {
    final storage = _FailingStorage();
    final store = ConfigurationStore(storage: storage);
    addTearDown(store.dispose);
    await store.load(legacy);
    await store.resetToDefaults();
    expect(store.current.deviceId, 'mb1001');
    expect(store.current.device.timeoutMinutes, 0);
    expect(storage.latest, storage.previous);
  });
}
