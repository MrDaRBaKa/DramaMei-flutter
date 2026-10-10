// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:convert';
import 'dart:io';

/// Read compatibility only, inside the current application's private sandbox.
/// Never imports tokens or real/API wallet data from demo files.
class BrandStateFiles {
  static const legacyAppearance = '_ui_preferences_v1.json';
  static const legacyDemo = '_fictional_demo_v1.json';

  static Future<Map<String, dynamic>?> read(
    Directory directory,
    String currentName,
    String legacySuffix,
  ) async {
    final current = File('${directory.path}/$currentName');
    if (!await directory.exists()) return null;
    File? source = await current.exists() ? current : null;
    if (source == null) {
      // Recognize the versioned schema suffix, independently of retired brands.
      // Stay inside this app sandbox; never follow links or guess among files.
      final candidates = await directory
          .list(followLinks: false)
          .where((entry) =>
              entry is File &&
              entry.path != current.path &&
              entry.uri.pathSegments.last.endsWith(legacySuffix),)
          .cast<File>()
          .toList();
      if (candidates.length > 1) {
        throw StateError('Ambiguous previous app state; files were preserved.');
      }
      if (candidates.isEmpty) return null;
      source = candidates.single;
    }
    final value = Map<String, dynamic>.from(
      jsonDecode(await source.readAsString()) as Map,
    );
    if (source.path != current.path) {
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
