// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

/// Application identity independent of the persistence or authentication provider.
class AuthSession {
  const AuthSession({
    required this.uid,
    this.email,
    this.displayName,
    this.isGuest = false,
    this.lastSignInAt,
  });

  final String uid;
  final String? email;
  final String? displayName;
  final bool isGuest;
  final DateTime? lastSignInAt;
}
