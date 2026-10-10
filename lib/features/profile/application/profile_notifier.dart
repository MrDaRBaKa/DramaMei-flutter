// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../domain/entities/transaction.dart';
import '../../../domain/entities/user.dart';

class ProfileState {
  const ProfileState({
    this.user,
    this.transactions = const [],
  });

  final AppUser? user;
  final List<Transaction> transactions;
}

List<Transaction> compactProfileTransactions(List<Transaction> transactions) {
  final seen = <String>{};
  final compacted = <Transaction>[];

  for (final transaction in transactions) {
    final key = _profileTransactionKey(transaction);
    if (seen.add(key)) {
      compacted.add(transaction);
    }
  }

  return compacted;
}

String _profileTransactionKey(Transaction transaction) {
  final reference = transaction.reference;
  if (reference != null && reference.isNotEmpty) {
    return '${transaction.type.name}:$reference';
  }

  return transaction.id;
}

class ProfileNotifier extends AsyncNotifier<ProfileState> {
  StreamSubscription<List<Transaction>>? _txSub;
  StreamSubscription<AppUser>? _userSub;

  @override
  Future<ProfileState> build() async {
    final auth = ref.watch(currentSessionProvider).value;
    if (auth == null) {
      return const ProfileState();
    }

    final userRepo = ref.read(userRepositoryProvider);
    final txRepo = ref.read(transactionRepositoryProvider);
    final firstUser = Completer<AppUser>();
    var latestTransactions = const <Transaction>[];

    _userSub = userRepo.watch(auth.uid).listen(
      (user) {
        if (!firstUser.isCompleted) {
          firstUser.complete(user);
        }
        state = AsyncData(
          ProfileState(user: user, transactions: latestTransactions),
        );
      },
      onError: firstUser.completeError,
    );
    _txSub = txRepo.watchForUser(auth.uid).listen((transactions) {
      latestTransactions = compactProfileTransactions(transactions);
      state = AsyncData(
        ProfileState(
          user: state.value?.user,
          transactions: latestTransactions,
        ),
      );
    });
    ref.onDispose(() {
      _userSub?.cancel();
      _txSub?.cancel();
    });

    final user = await firstUser.future;
    return ProfileState(user: user, transactions: latestTransactions);
  }
}

final profileNotifierProvider =
    AsyncNotifierProvider<ProfileNotifier, ProfileState>(
  ProfileNotifier.new,
);
