import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider/path_provider.dart';

/// ADB captures the actual emulator, including native video surfaces. No HTTP,
/// screenshot substitution or account data is used by this test-only handshake.
Future<void> nativeScreenshot(WidgetTester tester, String name) async {
  const run = String.fromEnvironment('CAPTURE_RUN');
  if (run.isEmpty) return;
  await tester.pump(const Duration(milliseconds: 300));
  expect(tester.takeException(), isNull);
  await tester.runAsync(() async {
    final directory = await getTemporaryDirectory();
    final ready = File('${directory.path}/phase2d-visual-ready.json');
    final ack = File('${directory.path}/phase2d-visual-ack.json');
    await ready.writeAsString(jsonEncode({'run': run, 'name': name}),
        flush: true,);
    for (var i = 0; i < 600; i++) {
      if (await ack.exists()) {
        try {
          final value = Map<String, dynamic>.from(
              jsonDecode(await ack.readAsString()) as Map,);
          if (value['run'] == run && value['name'] == name) return;
        } catch (_) {}
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    throw StateError(
        'The local ADB screenshot coordinator did not acknowledge $name.',);
  });
}
