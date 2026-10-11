// Copyright (c) 2026 Mahmoud Fouda. First-party terms: LICENSE.md.

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'api_client.dart';
import 'api_session.dart';

abstract interface class VerifiedRewardAdPresenter {
  Future<void> show({
    required String unit,
    required String userId,
    required String nonce,
  });
}

/// SDK completion is only a reason to query the server, never a Coins grant.
class AdMobVerifiedPresenter implements VerifiedRewardAdPresenter {
  @override
  Future<void> show({
    required String unit,
    required String userId,
    required String nonce,
  }) async {
    final consent = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((error) {
        if (!consent.isCompleted) {
          if (error == null) {
            consent.complete();
          } else {
            consent.completeError(const ApiFailure('AD_UNAVAILABLE'));
          }
        }
      }),
      (_) {
        if (!consent.isCompleted) {
          consent.completeError(const ApiFailure('AD_UNAVAILABLE'));
        }
      },
    );
    await consent.future.timeout(const Duration(seconds: 30));
    if (!await ConsentInformation.instance.canRequestAds()) {
      throw const ApiFailure('AD_UNAVAILABLE');
    }
    await MobileAds.instance.initialize();
    final loaded = Completer<RewardedAd>();
    var loadTimedOut = false;
    await RewardedAd.load(
      adUnitId: unit,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          if (!loaded.isCompleted && !loadTimedOut) {
            loaded.complete(ad);
          } else {
            ad.dispose();
          }
        },
        onAdFailedToLoad: (_) {
          if (!loaded.isCompleted) {
            loaded.completeError(const ApiFailure('AD_UNAVAILABLE'));
          }
        },
      ),
    );
    final ad = await loaded.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        loadTimedOut = true;
        throw const ApiFailure('AD_UNAVAILABLE');
      },
    );
    try {
      await ad.setServerSideOptions(
        ServerSideVerificationOptions(userId: userId, customData: nonce),
      );
      final dismissed = Completer<void>();
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (_) {
          if (!dismissed.isCompleted) dismissed.complete();
        },
        onAdFailedToShowFullScreenContent: (_, __) {
          if (!dismissed.isCompleted) {
            dismissed.completeError(const ApiFailure('AD_UNAVAILABLE'));
          }
        },
      );
      await ad.show(onUserEarnedReward: (_, __) {});
      await dismissed.future.timeout(const Duration(minutes: 5));
    } finally {
      await ad.dispose();
    }
  }
}

class ApiBusiness {
  ApiBusiness(
    this.session, {
    VerifiedRewardAdPresenter? presenter,
    this.pollDelay = const Duration(seconds: 2),
  }) : presenter = presenter ?? AdMobVerifiedPresenter();
  final ApiSession session;
  final VerifiedRewardAdPresenter presenter;
  final Duration pollDelay;
  Future<Map<String, dynamic>> rewards() async => apiMap(
        (await session.api
            .request('GET', 'rewards', authenticated: true))['data'],
      );
  Future<Map<String, dynamic>> plans() async =>
      apiMap((await session.api.request('GET', 'subscription-plans'))['data']);
  Future<Map<String, dynamic>> subscription() async => apiMap(
        (await session.api
            .request('GET', 'subscription', authenticated: true))['data'],
      );
  Future<void> claim(int id) async {
    await session.api
        .request('POST', 'rewards/tasks/$id/claim', authenticated: true);
    await session.refresh();
  }

  Future<bool> watchAd() async {
    final token = session.api.token;
    if (token == null) throw const ApiFailure('UNAUTHENTICATED');
    final config = await rewards();
    if (config['ads_enabled'] != true) {
      throw const ApiFailure('REWARDS_DISABLED');
    }
    if (session.api.token != token) throw const ApiFailure('CANCELLED');
    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      _ => throw const ApiFailure('AD_UNAVAILABLE')
    };
    final intent = apiMap(
      (await session.api.request(
        'POST',
        'rewards/ad-intents',
        authenticated: true,
        body: {'platform': platform},
      ))['data'],
    );
    if (session.api.token != token) throw const ApiFailure('CANCELLED');
    await presenter.show(
      unit: intent['ad_unit_id'] as String,
      userId: intent['user_id'] as String,
      nonce: intent['nonce'] as String,
    );
    for (var i = 0; i < 5; i++) {
      if (session.api.token != token) throw const ApiFailure('CANCELLED');
      final status = apiMap(
        (await session.api.request(
          'GET',
          'rewards/ad-intents/${intent['nonce']}',
          authenticated: true,
        ))['data'],
      );
      if (status['status'] == 'verified') {
        await session.refresh();
        return true;
      }
      if (status['status'] != 'pending') break;
      await Future<void>.delayed(pollDelay);
    }
    return false;
  }
}
