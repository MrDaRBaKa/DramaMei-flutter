import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/core/branding/legacy_state_files.dart';
import 'package:dramamei/core/settings/ui_preferences.dart';
import 'package:dramamei/data/demo/demo_state_store.dart';

void main() {
  late Directory directory;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('dramamei-state-test-');
  });
  tearDown(() async => directory.delete(recursive: true));

  test('appearance migration preserves old data and uses new writes', () async {
    final legacy =
        File('${directory.path}/retired${BrandStateFiles.legacyAppearance}');
    await legacy.writeAsString('{"language":"ar","theme":"light"}');
    final original = await legacy.readAsBytes();
    final store = FileUiPreferenceStore(directory: directory);
    expect(await store.read(), {'language': 'ar', 'theme': 'light'});
    await store.write({'language': 'en', 'theme': 'system'});
    expect(await store.read(), {'language': 'en', 'theme': 'system'});
    expect(await legacy.readAsBytes(), original);
    expect(
      await File('${directory.path}/dramamei_ui_preferences_v1.json').exists(),
      isTrue,
    );
  });

  test('fictional demo migration retains wallet and progress without merging',
      () async {
    final value = {
      'coins': 47,
      'progress': {'e3': 12},
      'entitlements': ['e3'],
    };
    final legacy =
        File('${directory.path}/retired${BrandStateFiles.legacyDemo}');
    await legacy.writeAsString(jsonEncode(value));
    final store = FileDemoStateStore(directory: directory);
    expect(await store.read(), value);
    await store.write({
      'coins': 22,
      'progress': {'e3': 18},
    });
    expect(await store.read(), {
      'coins': 22,
      'progress': {'e3': 18},
    });
    expect(jsonDecode(await legacy.readAsString()), value);
  });

  test('failed copy still reads valid legacy appearance and leaves it intact',
      () async {
    final legacy =
        File('${directory.path}/retired${BrandStateFiles.legacyAppearance}');
    await legacy.writeAsString('{"language":"ar"}');
    await Directory('${directory.path}/dramamei_ui_preferences_v1.json')
        .create();
    expect(
      await FileUiPreferenceStore(directory: directory).read(),
      {'language': 'ar'},
    );
    expect(await legacy.readAsString(), '{"language":"ar"}');
  });

  test('corrupt new state never restores an older wallet over it', () async {
    await File('${directory.path}/retired${BrandStateFiles.legacyDemo}')
        .writeAsString('{"coins":999}');
    await File('${directory.path}/dramamei_fictional_demo_v1.json')
        .writeAsString('corrupt');
    expect(
      FileDemoStateStore(directory: directory).read(),
      throwsFormatException,
    );
  });

  test('ambiguous previous files are preserved without importing a wallet',
      () async {
    for (final prefix in ['retired', 'other']) {
      await File('${directory.path}/$prefix${BrandStateFiles.legacyDemo}')
          .writeAsString('{"coins":999}');
    }
    expect(FileDemoStateStore(directory: directory).read(), throwsStateError);
    expect(await directory.list().length, 2);
    expect(
        await File('${directory.path}/dramamei_fictional_demo_v1.json')
            .exists(),
        isFalse,);
  });
}
