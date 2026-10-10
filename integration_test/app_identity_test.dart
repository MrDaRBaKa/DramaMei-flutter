import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:dramamei/data/api/secure_session_store.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('DramaMei native channels and isolated encrypted store work',
      (tester) async {
    // Fictional storage payload; never an API token or existing user's namespace.
    final store = NativeSecureSessionStore('identity-verification-only');
    await store.clear();
    try {
      expect(await store.read(), isNull);
      await store.write('fictional-storage-roundtrip');
      expect(
          await NativeSecureSessionStore('identity-verification-only').read(),
          'fictional-storage-roundtrip',);
      const player = MethodChannel('dramamei/player-ui');
      await player.invokeMethod<void>('enter');
      await player.invokeMethod<void>('exit');
      await store.clear();
      expect(await store.read(), isNull);
    } finally {
      await const MethodChannel('dramamei/player-ui')
          .invokeMethod<void>('exit');
      await store.clear();
    }
  });
}
