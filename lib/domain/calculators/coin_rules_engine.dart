import '../entities/v3_entities.dart';

class MilestoneTier {
  final String id;
  final Duration threshold;
  final int coinReward;

  const MilestoneTier({
    required this.id,
    required this.threshold,
    required this.coinReward,
  });
}

class SpendResult {
  final bool success;
  final int newBalance;

  const SpendResult({required this.success, required this.newBalance});
}

/// Pure Dart gentle game-design coin rules engine.
/// - Default: +10 coins per completion, -3 per miss (configurable to 0).
/// - Balance NEVER goes below 0.
/// - Never touches avatar stage, level, or lifetime progress.
class CoinRulesEngine {
  const CoinRulesEngine._();

  static const List<MilestoneTier> milestones = [
    MilestoneTier(id: '24h', threshold: Duration(hours: 24), coinReward: 25),
    MilestoneTier(id: '3d', threshold: Duration(days: 3), coinReward: 50),
    MilestoneTier(id: '1w', threshold: Duration(days: 7), coinReward: 100),
    MilestoneTier(id: '2w', threshold: Duration(days: 14), coinReward: 150),
    MilestoneTier(id: '1m', threshold: Duration(days: 30), coinReward: 250),
    MilestoneTier(id: '90d', threshold: Duration(days: 90), coinReward: 500),
    MilestoneTier(id: '1y', threshold: Duration(days: 365), coinReward: 1000),
  ];

  /// Applies [delta] to [currentBalance], clamping strictly at >= 0.
  static int applyDelta(int currentBalance, int delta) {
    final safeCurrent = currentBalance < 0 ? 0 : currentBalance;
    final next = safeCurrent + delta;
    return next < 0 ? 0 : next;
  }

  /// Coins awarded for completing a Daily, To-Do, or Positive Habit.
  static int coinsForCompletion(CoinRulesConfig config) => config.normalized().earnPerTask;

  /// Coin adjustment for a missed Daily (returns <= 0; returns 0 when penalty is disabled).
  static int coinsForMiss(CoinRulesConfig config) => -config.normalized().penaltyPerMiss;

  /// Coin adjustment for tapping a Negative Habit (returns <= 0; returns 0 when penalty is disabled).
  static int coinsForNegativeHabit(CoinRulesConfig config) =>
      -config.normalized().negativeHabitPenalty;

  /// Attempts to redeem a custom reward of [cost] coins.
  static SpendResult spendCoins(int currentBalance, int cost) {
    final safeBalance = currentBalance < 0 ? 0 : currentBalance;
    if (cost <= 0) {
      return SpendResult(success: true, newBalance: safeBalance);
    }
    if (safeBalance < cost) {
      return SpendResult(success: false, newBalance: safeBalance);
    }
    return SpendResult(success: true, newBalance: safeBalance - cost);
  }

  /// Returns all milestone tiers reached by [elapsed] that are NOT yet in [alreadyAwardedIds].
  static List<MilestoneTier> pendingMilestones({
    required Duration elapsed,
    required Set<String> alreadyAwardedIds,
  }) {
    if (elapsed.isNegative) return const [];
    return milestones
        .where((m) => elapsed >= m.threshold && !alreadyAwardedIds.contains(m.id))
        .toList();
  }
}
