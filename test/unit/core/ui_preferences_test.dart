import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/core/settings/ui_preferences.dart';
import 'package:dramamei/core/l10n/app_strings.dart';

class MemoryPreferences implements UiPreferenceStore {
  Map<String, dynamic>? value;
  bool failRead = false, failWrite = false;
  @override
  Future<Map<String, dynamic>?> read() async {
    if (failRead) throw const FormatException('corrupt appearance data');
    return value;
  }

  @override
  Future<void> write(Map<String, dynamic> data) async {
    if (failWrite) throw StateError('storage unavailable');
    value = Map.of(data);
  }
}

void main() {
  test('language and theme survive a new preference controller', () async {
    final store = MemoryPreferences();
    final first = UiPreferencesNotifier(store);
    await first.select(language: 'ar', theme: ThemeMode.light);
    first.dispose();
    final restored = UiPreferencesNotifier(store);
    await restored.ready;
    expect(restored.state.locale, const Locale('ar'));
    expect(restored.state.theme, ThemeMode.light);
    expect(store.value!.keys, unorderedEquals(['language', 'theme']));
    await restored.select(deviceLanguage: true, theme: ThemeMode.system);
    expect(restored.state.locale, isNull);
    restored.dispose();
  });
  test('corrupt or unknown preferences fall back without touching session data',
      () async {
    final store = MemoryPreferences()..failRead = true;
    final notifier = UiPreferencesNotifier(store);
    await notifier.ready;
    expect(notifier.state.locale, isNull);
    expect(notifier.state.theme, ThemeMode.dark);
    notifier.dispose();
    store.failRead = false;
    store.value = {'language': 'unsupported', 'theme': 'invalid'};
    final invalid = UiPreferencesNotifier(store);
    await invalid.ready;
    expect(invalid.state.locale, isNull);
    expect(invalid.state.theme, ThemeMode.dark);
    invalid.dispose();
  });
  test('failed writes retain runtime choice and recover on retry', () async {
    final store = MemoryPreferences()..failWrite = true;
    final notifier = UiPreferencesNotifier(store);
    await notifier.select(language: 'ar', theme: ThemeMode.light);
    expect(notifier.state.failed, isTrue);
    expect(notifier.state.language, 'ar');
    store.failWrite = false;
    await notifier.select(theme: ThemeMode.dark);
    expect(notifier.state.failed, isFalse);
    expect(store.value!['language'], 'ar');
    notifier.dispose();
  });
  test('rapid choices persist in order', () async {
    final store = MemoryPreferences();
    final notifier = UiPreferencesNotifier(store);
    await Future.wait([
      notifier.select(language: 'ar'),
      notifier.select(language: 'en'),
      notifier.select(theme: ThemeMode.light),
    ]);
    expect(store.value, {'language': 'en', 'theme': 'light'});
    notifier.dispose();
  });
  test(
      'Arabic interpolation localizes numbers and preserves unknown server content',
      () {
    const strings = AppStrings(Locale('ar'));
    expect(strings.text('EP.{number}', {'number': 12}), 'الحلقة ١٢');
    expect(strings.number(-30), '-٣٠');
    expect(strings.text('Untranslated administrator title'),
        'Untranslated administrator title',);
    for (final entry in arabicMessages.entries) {
      final placeholders = RegExp(r'\{\w+\}');
      expect(
          placeholders.allMatches(entry.value).map((m) => m[0]).toList(),
          unorderedEquals(
              placeholders.allMatches(entry.key).map((m) => m[0]).toList(),),
          reason: entry.key,);
    }
  });
}
