// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

class RewardProgress {
  const RewardProgress({
    required this.bonus,
    required this.unlockCost,
  });

  factory RewardProgress.fromBonus(int bonus, {int unlockCost = 60}) {
    return RewardProgress(bonus: bonus, unlockCost: unlockCost);
  }

  final int bonus;
  final int unlockCost;

  double get fraction => (bonus / unlockCost).clamp(0, 1).toDouble();
  int get remaining => (unlockCost - bonus).clamp(0, unlockCost);
}
