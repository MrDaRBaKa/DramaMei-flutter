// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:io';

import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

Future<File>? _demoVideo;

Future<File> _copyDemoVideo() async {
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/dramamei_demo_test.mp4');
  final data = await rootBundle.load('assets/demo/demo_test.mp4');
  await file.writeAsBytes(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    flush: true,
  );
  return file;
}

/// BetterPlayer has a file source, not an asset source. Copy our bundled MP4
/// to the application cache, then play it without an HTTP server.
Future<BetterPlayerDataSource> playbackDataSource(String url) async {
  if (url.startsWith('asset://')) {
    final asset = url.substring(8);
    if (asset != 'assets/demo/demo_test.mp4') {
      throw StateError('Unknown bundled demo video.');
    }
    // Serialize the first copy so rapid navigation cannot play a partial file.
    try {
      final file = await (_demoVideo ??= _copyDemoVideo());
      return BetterPlayerDataSource.file(file.path);
    } catch (_) {
      _demoVideo = null;
      rethrow;
    }
  }
  return BetterPlayerDataSource.network(
    url,
    cacheConfiguration: const BetterPlayerCacheConfiguration(useCache: true),
  );
}
