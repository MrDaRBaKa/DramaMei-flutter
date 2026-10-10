// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:convert';
import 'dart:io';

/// Read compatibility only, inside the current application's private sandbox.
/// Never imports tokens or real/API wallet data from demo files.
class BrandStateFiles {
  static const legacyAppearance = 'shortigo_ui_preferences_v1.json';
  static const legacyDemo = 'shortigo_fictional_demo_v1.json';

  static Future<Map<String, dynamic>?> read(
    Directory directory,
    String currentName,
    String legacyName,
  ) async {
    final current = File('${directory.path}/$currentName');
    final legacy = File('${directory.path}/$legacyName');
    final source = await current.exists() ? current : legacy;
    if (!await source.exists()) return null;
    final value = Map<String, dynamic>.from(
      jsonDecode(await source.readAsString()) as Map,
    );
    if (source.path == legacy.path) {
      // A failed copy must not hide the valid old settings. Keep the original.
      try {
        final pending = File('${current.path}.pending');
        await pending.writeAsString(jsonEncode(value), flush: true);
        await pending.rename(current.path);
      } on FileSystemException {
        // A future successful write can finish migration.
      }
    }
    return value;
  }
}
