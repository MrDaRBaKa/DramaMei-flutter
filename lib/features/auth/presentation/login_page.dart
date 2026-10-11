// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers.dart';
import '../../../bootstrap/local_api_bootstrap.dart';
import '../../../core/error/friendly_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../application/auth_notifier.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _email = TextEditingController(),
      _name = TextEditingController(),
      _password = TextEditingController();
  bool _register = false, _visible = false;
  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final demo = ref.watch(isLocalDemoProvider);
    final state = ref.watch(authNotifierProvider);
    return Scaffold(
      appBar: AppBar(
        title: const BrandHeader(tagline: false),
        actions: [
          IconButton(
            tooltip: context.t('Settings'),
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(26),
          children: [
            const SizedBox(height: 34),
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: BrandMark(size: 66),
            ),
            const SizedBox(height: 24),
            Text(
              context.t(_register ? 'Create account' : 'Welcome back'),
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 10),
            Text(
              context.t('A world of stories awaits.'),
              style: TextStyle(color: context.muted),
            ),
            const SizedBox(height: 30),
            if (demo) ...[
              const NoticeCard(
                title: 'Demo Guest',
                message: 'No real ads or purchases.',
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.go('/discover'),
                child: const LText('Continue as Demo Guest'),
              ),
            ] else ...[
              if (_register) ...[
                TextField(
                  controller: _name,
                  decoration: InputDecoration(labelText: context.t('Name')),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _email,
                textDirection: TextDirection.ltr,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: InputDecoration(labelText: context.t('Email')),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _password,
                obscureText: !_visible,
                autocorrect: false,
                enableSuggestions: false,
                textDirection: TextDirection.ltr,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: context.t('Password'),
                  suffixIcon: IconButton(
                    tooltip:
                        context.t(_visible ? 'Hide password' : 'Show password'),
                    icon: Icon(
                      _visible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: () => setState(() => _visible = !_visible),
                  ),
                ),
                onSubmitted: (_) => state.isLoading ? null : _submit(),
              ),
              if (_register)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    context.t(
                      'Use 12+ characters, upper/lower case, a number and a symbol.',
                    ),
                    style: TextStyle(color: context.muted, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 22),
              if (state.hasError)
                Text(
                  context.t(friendlyErrorFor(state.error!).message),
                  style: TextStyle(color: context.palette.error),
                ),
              if (state.valueOrNull?.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    context.t(state.valueOrNull!.error!),
                    style: TextStyle(color: context.palette.error),
                  ),
                ),
              FilledButton(
                onPressed: state.isLoading ? null : _submit,
                child: state.isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : LText(_register ? 'Create account' : 'Sign in'),
              ),
              const SizedBox(height: 12),
              if (ref.watch(isLocalApiProvider)) ...[
                TextButton(
                  onPressed:
                      state.isLoading ? null : () => context.go('/discover'),
                  child: const LText('Continue as guest'),
                ),
                TextButton(
                  onPressed: state.isLoading ? null : _reset,
                  child: const LText('Forgot password'),
                ),
              ],
              TextButton(
                onPressed: state.isLoading
                    ? null
                    : () => setState(() => _register = !_register),
                child: LText(
                  _register ? 'I have an account' : 'Create a new account',
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _reset() async {
    try {
      await ref.read(apiSessionProvider).sendPasswordReset(_email.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.t(
                'If the account exists, a secure reset link will be emailed.',
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t(friendlyErrorFor(e).message))),
        );
      }
    }
  }

  Future<void> _submit() async {
    final notifier = ref.read(authNotifierProvider.notifier);
    if (_register) {
      await notifier.registerWithEmail(
        _email.text.trim(),
        _password.text,
        name: _name.text.trim(),
      );
    } else {
      await notifier.signInWithEmail(_email.text.trim(), _password.text);
    }
    if (mounted &&
        (ref.read(currentSessionProvider).valueOrNull != null ||
            ref.read(authNotifierProvider).valueOrNull?.user != null)) {
      context.go('/discover');
    }
  }
}
