// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../data/api/api_client.dart';

class AccountDeletionState {
  const AccountDeletionState({
    this.isDeleting = false,
    this.error,
  });

  final bool isDeleting;
  final String? error;
}

class AccountDeletionNotifier extends Notifier<AccountDeletionState> {
  static const _recentLoginWindow = Duration(minutes: 5);

  @override
  AccountDeletionState build() => const AccountDeletionState();

  Future<bool> deleteAccount() async {
    final gateway = ref.read(authGatewayProvider);
    final user = gateway.currentUser;
    if (user == null) {
      state = const AccountDeletionState(error: 'Sign in again to continue.');
      return false;
    }

    final lastSignIn = user.lastSignInAt;
    if (lastSignIn == null ||
        DateTime.now().difference(lastSignIn) > _recentLoginWindow) {
      state = const AccountDeletionState(
        error: 'For your security, sign out and sign in again before deleting '
            'your account.',
      );
      return false;
    }

    state = const AccountDeletionState(isDeleting: true);
    try {
      await ref.read(userRepositoryProvider).deletePersonalData(user.uid);
      await gateway.deleteCurrentUser();
      state = const AccountDeletionState();
      return true;
    } on ApiFailure catch (error) {
      final message = error.code == 'REQUIRES_RECENT_LOGIN'
          ? 'For your security, sign out and sign in again before deleting '
              'your account.'
          : error.message;
      state = AccountDeletionState(error: message);
      return false;
    } catch (error) {
      state = AccountDeletionState(error: error.toString());
      return false;
    }
  }
}

final accountDeletionNotifierProvider =
    NotifierProvider<AccountDeletionNotifier, AccountDeletionState>(
  AccountDeletionNotifier.new,
);
