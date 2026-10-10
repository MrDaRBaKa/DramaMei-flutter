// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../branding/legacy_state_files.dart';

/// Only appearance preferences belong here. Never tokens, entitlements or Coins.
abstract class UiPreferenceStore {
  Future<Map<String, dynamic>?> read();
  Future<void> write(Map<String, dynamic> value);
}

class FileUiPreferenceStore implements UiPreferenceStore {
  FileUiPreferenceStore({this.directory});
  final Directory? directory;
  Future<Directory> _directory() async =>
      directory ?? await getApplicationSupportDirectory();
  Future<File> _file() async => File(
        '${(await _directory()).path}/dramamei_ui_preferences_v1.json',
      );
  @override
  Future<Map<String, dynamic>?> read() async {
    return BrandStateFiles.read(
      await _directory(),
      'dramamei_ui_preferences_v1.json',
      BrandStateFiles.legacyAppearance,
    );
  }

  @override
  Future<void> write(Map<String, dynamic> value) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final pending = File('${file.path}.pending');
    await pending.writeAsString(jsonEncode(value), flush: true);
    await pending.rename(file.path);
  }
}

class UiPreferences {
  const UiPreferences({
    this.language,
    this.theme = ThemeMode.dark,
    this.failed = false,
  });
  final String? language;
  final ThemeMode theme;
  final bool failed;
  Locale? get locale => language == null ? null : Locale(language!);
  Map<String, dynamic> get json => {'language': language, 'theme': theme.name};
}

class UiPreferencesNotifier extends StateNotifier<UiPreferences> {
  UiPreferencesNotifier(this.store) : super(const UiPreferences()) {
    ready = _load();
  }
  final UiPreferenceStore store;
  late final Future<void> ready;
  Future<void> _writes = Future.value();
  Future<void> _load() async {
    try {
      final value = await store.read();
      if (!mounted || value == null) return;
      final language = value['language'];
      state = UiPreferences(
        language: ['ar', 'en'].contains(language) ? language as String : null,
        theme: ThemeMode.values.firstWhere(
          (t) => t.name == value['theme'],
          orElse: () => ThemeMode.dark,
        ),
      );
    } catch (_) {
      /* Missing/corrupt appearance data never affects account state. */
    }
  }

  Future<void> select({
    String? language,
    ThemeMode? theme,
    bool deviceLanguage = false,
  }) async {
    await ready;
    if (!mounted) return;
    assert(language == null || ['ar', 'en'].contains(language));
    final next = UiPreferences(
      language: deviceLanguage ? null : language ?? state.language,
      theme: theme ?? state.theme,
    );
    state = next;
    final operation =
        _writes.catchError((_) {}).then((_) => store.write(next.json));
    _writes = operation;
    try {
      await operation;
    } catch (_) {
      if (mounted && identical(state, next)) {
        state = UiPreferences(
          language: next.language,
          theme: next.theme,
          failed: true,
        );
      }
    }
  }
}

final uiPreferenceStoreProvider =
    Provider<UiPreferenceStore>((_) => FileUiPreferenceStore());
final uiPreferencesProvider =
    StateNotifierProvider<UiPreferencesNotifier, UiPreferences>(
  (ref) => UiPreferencesNotifier(ref.read(uiPreferenceStoreProvider)),
);
