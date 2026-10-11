// Copyright (c) 2026 Mahmoud Fouda. First-party terms: LICENSE.md.

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/app.dart';
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/core/router/app_router.dart';
import 'package:dramamei/core/settings/ui_preferences.dart';
import 'package:dramamei/data/api/api_client.dart';
import '../unit/core/ui_preferences_test.dart' show MemoryPreferences;
import '../unit/data/api_integration_test.dart'
    show FixtureTransport, MemorySessionStore;

class TaskTransport extends FixtureTransport {
  bool claimed = false, removed = false;
  int claimRequests = 0;
  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers,
    Object? body,
    Duration timeout,
    ApiCancellation? cancellation,
  ) async {
    final path = uri.path.replaceFirst('/api/v1/', '');
    if (path == 'rewards') {
      return ApiResponse(
        200,
        jsonEncode({
          'data': {
            'ads_enabled': false,
            'tasks': removed ? <Map<String, dynamic>>[] : [
              {
                'id': 42,
                'title_en': 'Daily check-in',
                'title_ar': 'الحضور اليومي',
                'kind': 'daily_login',
                'recurrence': 'daily',
                'threshold': 1,
                'bonus_coins': 7,
                'eligible': true,
                'claimed': claimed,
              },
            ],
          },
        }),
      );
    }
    if (path == 'rewards/tasks/42/claim') {
      claimRequests++;
      if (removed) {
        return ApiResponse(
          404,
          jsonEncode({'error': {'code': 'TASK_UNAVAILABLE'}}),
        );
      }
      if (!claimed) bonus += 7;
      claimed = true;
      return ApiResponse(200, jsonEncode({'data': {'claimed': true}}));
    }
    return super.send(uri, method, headers, body, timeout, cancellation);
  }
}

void main() {
  for (final removed in [false, true]) {
    testWidgets(
      removed
          ? 'cached removed task shows unavailable without local credit'
          : 'daily claim refreshes server balance and prevents a second tap',
      (tester) async {
        final transport = TaskTransport();
        final composition = LocalApiComposition(
          ApiConfig('http://127.0.0.1:8001'),
          storage: MemorySessionStore(),
          transport: transport,
        );
        await composition.session.signInWithEmail(
          'viewer@fixture.invalid',
          'fictional input',
        );
        final router = buildRouter(requireAuth: false, recordNavigation: false)
          ..go('/rewards');
        final container = ProviderContainer(
          overrides: [
            ...composition.overrides,
            uiPreferenceStoreProvider.overrideWithValue(
              MemoryPreferences()..value = {'language': 'en', 'theme': 'light'},
            ),
          ],
        );
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: DramaMeiApp(router: router),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Resets at platform midnight.'), findsOneWidget);
        transport.removed = removed;
        await tester.ensureVisible(find.text('Claim reward'));
        await tester.tap(find.text('Claim reward'));
        await tester.pumpAndSettle();
        expect(transport.claimRequests, 1);
        expect(composition.session.user!.bonus, removed ? 60 : 67);
        expect(
          find.text(
            removed
                ? 'This task is no longer available. Refresh your rewards.'
                : 'Reward verified',
          ),
          findsOneWidget,
        );
        if (!removed) expect(find.text('Claimed'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        container.dispose();
        composition.session.dispose();
      },
    );
  }
}
