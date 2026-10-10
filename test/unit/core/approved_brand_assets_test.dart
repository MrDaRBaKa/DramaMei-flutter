import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/core/branding/brand_contacts.dart';

void main() {
  test('approved platform exports have correct sizes and opaque iOS icons', () {
    final manifest = jsonDecode(
        File('assets/branding/dramamei/production-assets.json')
            .readAsStringSync(),) as Map<String, dynamic>;
    expect(manifest['approved'], isTrue);
    for (final value in manifest['exports'] as List) {
      final entry = value as Map<String, dynamic>;
      final bytes = File(entry['path'] as String).readAsBytesSync();
      final data = ByteData.sublistView(bytes);
      expect(data.getUint32(16), entry['width'],
          reason: entry['path'] as String,);
      expect(data.getUint32(20), entry['height'],
          reason: entry['path'] as String,);
      if ((entry['path'] as String).contains('AppIcon.appiconset')) {
        expect(bytes[25], 2, reason: 'iOS icon must be opaque RGB, not alpha');
      }
    }
  });
  test('future support contacts reject unsafe schemes and embedded credentials',
      () {
    for (final url in [
      'javascript:alert(1)',
      'http://example.invalid',
      'https://user:password@example.invalid',
    ]) {
      expect(
          () =>
              BrandContact(label: 'DramaMei Support', address: Uri.parse(url)),
          throwsArgumentError,);
    }
    expect(
        BrandContact(
                label: 'DramaMei Support',
                address: Uri.parse('https://support.example.invalid'),)
            .address
            .scheme,
        'https',);
  });
}
