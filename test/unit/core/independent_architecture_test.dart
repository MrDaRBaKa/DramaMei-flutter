import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  bool isLegacyPackage(String name) =>
      name.contains('firebase') ||
      name == 'cloud_firestore' ||
      name.startsWith('cloud_firestore_') ||
      name == 'google_sign_in' ||
      name.startsWith('google_sign_in_');

  test('locked Flutter graph has no retired Firebase or Google login SDK', () {
    final graph =
        jsonDecode(File('.dart_tool/package_graph.json').readAsStringSync())
            as Map<String, dynamic>;
    final packages = graph['packages'] as List<dynamic>;
    expect(
      packages.where((p) =>
          isLegacyPackage((p as Map<String, dynamic>)['name'] as String),),
      isEmpty,
    );
  });

  test(
      'generated native plugin registrations contain no retired Firebase plugins',
      () {
    final metadata = jsonDecode(
      File('.flutter-plugins-dependencies').readAsStringSync(),
    ) as Map<String, dynamic>;
    final plugins = metadata['plugins'] as Map<String, dynamic>;
    for (final platform in plugins.values) {
      expect(
          (platform as List<dynamic>)
              .where((plugin) => isLegacyPackage(
                  (plugin as Map<String, dynamic>)['name'] as String,),),
          isEmpty,);
    }
  });

  test(
      'first-party runtime imports cannot introduce a hidden legacy SDK fallback',
      () {
    final imports = RegExp(r'''(?:import|export)\s+['"]package:([^/]+)/''');
    for (final source in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      for (final match in imports.allMatches(source.readAsStringSync())) {
        expect(isLegacyPackage(match.group(1)!), isFalse, reason: source.path);
      }
    }
  });
}
