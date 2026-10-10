// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:freezed_annotation/freezed_annotation.dart';

part 'episode.freezed.dart';
part 'episode.g.dart';

@freezed
abstract class Episode with _$Episode {
  const factory Episode({
    required String id,
    required String seriesId,
    required int order,
    required String videoUrl,
    required String thumbnailUrl,
    required int durationSec,
    @Default(false) bool isVipLocked,
    int? bonusUnlockCost,
    @Default(0) int watchCount,
    @Default(0) int likeCount,
    @Default(0) int shareCount,
  }) = _Episode;

  factory Episode.fromJson(Map<String, dynamic> json) =>
      _$EpisodeFromJson(json);
}

extension EpisodeAccess on Episode {
  bool get canUnlockWithBonus =>
      !isVipLocked && bonusUnlockCost != null && bonusUnlockCost! > 0;
}
