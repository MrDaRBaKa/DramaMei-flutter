// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../bootstrap/local_api_bootstrap.dart';
import '../../../domain/entities/auth_session.dart';

class AuthState {
  const AuthState({this.user, this.isLoading = false, this.error});
  final AuthSession? user;
  final bool isLoading;
  final String? error;
}

class AuthNotifier extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async =>
      AuthState(user: ref.watch(currentSessionProvider).value);

  Future<void> signInWithEmail(String email, String password) => _authenticate(
        () => ref.read(authGatewayProvider).signInWithEmail(email, password),
      );
  Future<void> registerWithEmail(String email, String password,
          {String? name,}) =>
      _authenticate(() async {
        final gateway = ref.read(authGatewayProvider);
        final api = ref.read(isLocalApiProvider);
        final user = api
            ? await ref
                .read(apiSessionProvider)
                .registerNamed(name ?? '', email, password)
            : await gateway.registerWithEmail(email, password);
        if (!api) await gateway.sendEmailVerification();
        return user;
      });
  Future<void> signInWithGoogle() => _authenticate(
        () => ref.read(authGatewayProvider).signInWithGoogle(),
      );
  Future<void> _authenticate(Future<AuthSession?> Function() action) async {
    state = const AsyncLoading<AuthState>().copyWithPrevious(state);
    try {
      state = AsyncData(AuthState(user: await action()));
    } catch (error) {
      state = AsyncData(AuthState(error: error.toString()));
    }
  }

  Future<void> signOut() async {
    await ref.read(authGatewayProvider).signOut();
    state =
        AsyncData(AuthState(user: ref.read(authGatewayProvider).currentUser));
  }
}

final authNotifierProvider =
    AsyncNotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
