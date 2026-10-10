import 'package:dramamei/domain/entities/auth_session.dart';
import 'package:dramamei/domain/interfaces/auth_gateway.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dramamei/core/providers.dart';
import 'package:dramamei/domain/interfaces/user_repository.dart';
import 'package:dramamei/features/profile/application/account_deletion_notifier.dart';

class _MockAuthGateway extends Mock implements AuthGateway {}

class _MockUserRepository extends Mock implements UserRepository {}

void main() {
  test('stale authentication is rejected before personal data is deleted',
      () async {
    final auth = _MockAuthGateway();
    final user = AuthSession(
      uid: 'user-1',
      lastSignInAt: DateTime.now().subtract(const Duration(minutes: 10)),
    );
    final repository = _MockUserRepository();
    when(() => auth.currentUser).thenReturn(user);
    final container = ProviderContainer(
      overrides: [
        authGatewayProvider.overrideWithValue(auth),
        userRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final deleted = await container
        .read(accountDeletionNotifierProvider.notifier)
        .deleteAccount();

    expect(deleted, isFalse);
    expect(
      container.read(accountDeletionNotifierProvider).error,
      contains('sign out and sign in again'),
    );
    verifyNever(() => repository.deletePersonalData(any()));
    verifyNever(auth.deleteCurrentUser);
  });
}
