// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

class AppConfig {
  const AppConfig({
    required this.dailyAdCap,
    required this.vipPriceMonthly,
  });

  final int dailyAdCap;
  final double vipPriceMonthly;

  static const defaults = AppConfig(
    dailyAdCap: 50,
    vipPriceMonthly: 4.99,
  );
}

abstract class AdminConfigGateway {
  Future<AppConfig> get();
  Stream<AppConfig> watch();
}
