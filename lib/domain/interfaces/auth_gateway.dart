// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import '../entities/auth_session.dart';

abstract class AuthGateway {
  Stream<AuthSession?> authStateChanges();
  AuthSession? get currentUser;
  Future<AuthSession> signInWithEmail(String email, String password);
  Future<AuthSession> registerWithEmail(String email, String password);
  Future<AuthSession?> signInWithGoogle();
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
  Future<void> sendEmailVerification();
  Future<void> deleteCurrentUser();
}
