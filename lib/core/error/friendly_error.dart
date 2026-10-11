// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/foundation.dart';
import '../../data/api/api_client.dart';

@immutable
class FriendlyError {
  const FriendlyError({required this.title, required this.message, this.cause});
  final String title;
  final String message;
  final Object? cause;

  @override
  String toString() => '$title: $message';
}

FriendlyError friendlyErrorFor(Object e) {
  if (e is ApiFailure) {
    if (e.code == 'TASK_UNAVAILABLE') {
      return FriendlyError(
        title: 'Task unavailable',
        message: 'This task is no longer available. Refresh your rewards.',
        cause: e,
      );
    }
    return FriendlyError(
        title: e.code == 'MEDIA_NOT_CONFIGURED'
            ? 'Media not configured'
            : 'API request unavailable',
        message: e.message,
        cause: e,);
  }
  final s = e.toString();
  if (s.contains('SocketException') || s.contains('Failed host lookup')) {
    return FriendlyError(
      title: 'No connection',
      message: 'Check your internet and try again.',
      cause: e,
    );
  }
  if (s.contains('TimeoutException')) {
    return FriendlyError(
      title: 'That took too long',
      message: 'Try again in a moment.',
      cause: e,
    );
  }
  return FriendlyError(
    title: 'Something went wrong',
    message: 'We hit an unexpected error. Pull to refresh or try again.',
    cause: e,
  );
}
