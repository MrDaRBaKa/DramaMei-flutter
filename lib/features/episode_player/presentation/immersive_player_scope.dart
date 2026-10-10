// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Scoped leases prevent a replacing player from being undone by old disposal.
class PlayerSystemUi {
  static const channel = MethodChannel('dramamei/player-ui');
  static int _leases = 0;
  static SystemUiOverlayStyle? _previous;
  static Future<void> _operations = Future.value();
  static int _generation = 0;
  static Future<void> _set(bool active, int generation) async {
    await SystemChrome.setEnabledSystemUIMode(
      active ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
    if (generation != _generation) return;
    try {
      await channel.invokeMethod<void>(active ? 'enter' : 'exit');
    } on MissingPluginException {
      /* iOS and tests use the Flutter system API. */
    }
  }

  static void enter({SystemUiOverlayStyle? restoreStyle}) {
    if (_leases++ == 0) _previous = restoreStyle;
    _operations = _set(true, ++_generation);
  }

  static void exit() {
    if (_leases == 0 || --_leases > 0) return;
    final generation = ++_generation;
    _operations = _set(false, generation).then((_) {
      if (generation == _generation && _previous != null) {
        SystemChrome.setSystemUIOverlayStyle(_previous!);
      }
    });
  }

  static Future<void> get settled => _operations;
}

class ImmersivePlayerScope extends StatefulWidget {
  const ImmersivePlayerScope({super.key, required this.child});
  final Widget child;
  @override
  State<ImmersivePlayerScope> createState() => _ImmersivePlayerScopeState();
}

class _ImmersivePlayerScopeState extends State<ImmersivePlayerScope> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entered) return;
    _entered = true;
    final dark = Theme.of(context).brightness == Brightness.dark;
    PlayerSystemUi.enter(
        restoreStyle: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            systemNavigationBarIconBrightness:
                dark ? Brightness.light : Brightness.dark,),);
  }

  bool _entered = false;

  @override
  void dispose() {
    PlayerSystemUi.exit();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        child: widget.child,
      );
}
