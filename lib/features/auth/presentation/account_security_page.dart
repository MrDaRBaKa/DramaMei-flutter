// Copyright (c) 2026 Mahmoud Fouda. First-party terms: LICENSE.md.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../bootstrap/local_api_bootstrap.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/error/friendly_error.dart';

class AccountSecurityPage extends ConsumerStatefulWidget {
  const AccountSecurityPage({super.key});
  @override
  ConsumerState<AccountSecurityPage> createState() =>
      _AccountSecurityPageState();
}

class _AccountSecurityPageState extends ConsumerState<AccountSecurityPage> {
  final current = TextEditingController(),
      password = TextEditingController(),
      confirmation = TextEditingController();
  bool busy = false;
  @override
  void dispose() {
    current.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> act(Future<void> Function() action) async {
    setState(() => busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t(friendlyErrorFor(e).message))),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.read(apiSessionProvider);
    return Scaffold(
      appBar: AppBar(title: const LText('Account security')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          if (session.mustChangePassword)
            const LText('Change your password to continue.'),
          for (final field in [
            (current, 'Current password'),
            (password, 'New password'),
            (confirmation, 'Confirm password'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: TextField(
                controller: field.$1,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(labelText: context.t(field.$2)),
              ),
            ),
          const LText(
            'Use 12+ characters, upper/lower case, a number and a symbol.',
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () => act(() async {
                      await session.changePassword(
                        current.text,
                        password.text,
                        confirmation.text,
                      );
                      if (context.mounted) context.go('/login');
                    }),
            child: const LText('Change password'),
          ),
          if (!session.mustChangePassword && !session.emailVerified)
            TextButton(
              onPressed: busy
                  ? null
                  : () => act(() async {
                        await session.sendEmailVerification();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                context.t('Verification link sent.'),
                              ),
                            ),
                          );
                        }
                      }),
              child: const LText('Verify email'),
            ),
          TextButton(
            onPressed: busy
                ? null
                : () => act(() async {
                      await session.signOut();
                      if (context.mounted) context.go('/login');
                    }),
            child: const LText('Sign out'),
          ),
        ],
      ),
    );
  }
}
