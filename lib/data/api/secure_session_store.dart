// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/services.dart';

abstract class SecureSessionStore {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> clear();
}

/// Small provider-neutral native boundary. No plaintext token-file fallback.
class NativeSecureSessionStore implements SecureSessionStore {
  NativeSecureSessionStore(this.namespace);
  final String namespace;
  static const _channel = MethodChannel('dramamei/secure-session');
  @override
  Future<String?> read() =>
      _channel.invokeMethod<String>('read', {'namespace': namespace});
  @override
  Future<void> write(String value) => _channel
      .invokeMethod<void>('write', {'namespace': namespace, 'value': value});
  @override
  Future<void> clear() =>
      _channel.invokeMethod<void>('clear', {'namespace': namespace});
}
