// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

/// Keep the instrumentation boundary without activating an external collector.
/// A future independent telemetry provider can implement this boundary.
Future<T> withTrace<T>(String name, Future<T> Function() body) async => body();
