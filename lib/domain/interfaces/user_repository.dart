// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import '../../domain/entities/user.dart';
import '../entities/transaction.dart';

abstract class UserRepository {
  Future<AppUser> byId(String id);
  Stream<AppUser> watch(String id);
  Future<void> createIfMissing(AppUser user);
  Future<void> setDailyCheckIn(String userId, DateTime at);
  Future<void> saveSeries({required String userId, required String seriesId});
  Future<void> unsaveSeries({required String userId, required String seriesId});
  Future<void> deletePersonalData(String userId);
  Future<void> grantDemoBonus({
    required String userId,
    required TxType type,
    required int amount,
    required String reference,
    DateTime? dailyCheckInAt,
  });
}
