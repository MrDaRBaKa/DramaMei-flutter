// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'app.dart';
import 'bootstrap/local_demo_bootstrap.dart';
import 'bootstrap/local_api_bootstrap.dart';
import 'data/api/api_client.dart';
import 'core/env/app_environment.dart';
import 'core/env/env.dart';
import 'core/l10n/app_strings.dart';
import 'core/router/app_router.dart';
import 'data/demo/demo_store.dart';
import 'data/demo/demo_state_store.dart';

Future<void> main({ApiTransport? localApiTransport}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  env = Env.fromDefines();
  if (env.appEnvironment == AppEnvironment.localApi ||
      env.appEnvironment == AppEnvironment.production) {
    HttpOverrides.global = null;
    final composition = LocalApiComposition(
      ApiConfig.fromDefines(),
      transport: localApiTransport,
      environment: env.appEnvironment,
    );
    runApp(LocalApiStartup(composition: composition));
    return;
  }
  // Reserved deployments never silently select a legacy backend.
  if (env.appEnvironment != AppEnvironment.localDemo) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              '${env.appEnvironment.name.toUpperCase()} is reserved for the future API.\n'
              'Run with --dart-define=APP_ENV=local_demo.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
    return;
  }
  HttpOverrides.global = OfflineHttpOverrides();
  final store = DemoStore(persistence: FileDemoStateStore());
  await store.restore();
  debugPrint('DramaMei LOCAL_DEMO: bundled media; no external services.');
  runApp(
    ProviderScope(
      overrides: localDemoOverrides(store),
      child: DramaMeiApp(
        router: buildRouter(requireAuth: false, recordNavigation: false),
      ),
    ),
  );
}

class LocalApiStartup extends StatefulWidget {
  const LocalApiStartup({super.key, required this.composition});
  final LocalApiComposition composition;
  @override
  State<LocalApiStartup> createState() => _LocalApiStartupState();
}

class _LocalApiStartupState extends State<LocalApiStartup> {
  late Future<void> _restore;
  late final GoRouter _router;
  late final List<Override> _overrides;
  @override
  void initState() {
    super.initState();
    _overrides = widget.composition.overrides;
    _router = buildRouter(
      requireAuth: true,
      allowGuestCatalog: true,
      mustChangePassword: () => widget.composition.session.mustChangePassword,
      recordNavigation: false,
      isLoggedIn: () => widget.composition.session.currentUser != null,
      loggedOutLocation: '/login',
      refreshListenable: widget.composition.session,
    );
    _restore = widget.composition.session.restore();
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
        overrides: _overrides,
        child: FutureBuilder<void>(
          future: _restore,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done ||
                snapshot.hasError) {
              return StartupAppearance(
                child: Scaffold(
                  body: Center(
                    child: snapshot.hasError
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const LText(
                                'Cannot restore the local API session. Check the server.',
                              ),
                              FilledButton(
                                onPressed: () => setState(() {
                                  _restore =
                                      widget.composition.session.restore();
                                }),
                                child: const LText('Retry'),
                              ),
                            ],
                          )
                        : const CircularProgressIndicator(),
                  ),
                ),
              );
            }
            return DramaMeiApp(router: _router);
          },
        ),
      );
}
