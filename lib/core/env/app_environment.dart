// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

enum AppEnvironment { localDemo, localApi, development, production }

AppEnvironment parseAppEnvironment(String value) => switch (value) {
      'local_demo' => AppEnvironment.localDemo,
      'local_api' => AppEnvironment.localApi,
      'development' => AppEnvironment.development,
      'production' => AppEnvironment.production,
      _ => throw ArgumentError.value(
          value,
          'APP_ENV',
          'Use local_demo, local_api, development, or production.',
        ),
    };

/// Safe default: old ENV and service credentials never select a live backend.
AppEnvironment get buildEnvironment => parseAppEnvironment(
      const String.fromEnvironment('APP_ENV', defaultValue: 'local_demo'),
    );
