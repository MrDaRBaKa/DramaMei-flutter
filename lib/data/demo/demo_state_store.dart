// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../core/branding/legacy_state_files.dart';

/// Fictional LOCAL_DEMO state only. Never used by API authentication or wallets.
abstract class DemoStateStore {
  Future<Map<String, dynamic>?> read();
  Future<void> write(Map<String, dynamic> value);
}

class FileDemoStateStore implements DemoStateStore {
  FileDemoStateStore({this.directory});
  final Directory? directory;
  Future<Directory> _directory() async =>
      directory ?? await getApplicationSupportDirectory();
  Future<File> _file() async => File(
        '${(await _directory()).path}/dramamei_fictional_demo_v1.json',
      );
  @override
  Future<Map<String, dynamic>?> read() async {
    return BrandStateFiles.read(
      await _directory(),
      'dramamei_fictional_demo_v1.json',
      BrandStateFiles.legacyDemo,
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
