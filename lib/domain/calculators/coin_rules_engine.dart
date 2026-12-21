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

  /// Converts raw snake_case DB ledger reasons into clean human-readable titles
  /// with zero underscores.
  static String formatLedgerReason(String rawReason) {
    final r = rawReason.trim();
    if (r.isEmpty) return 'Coin Activity';
    if (r.startsWith('reward_redeemed:')) {
      final title = r.substring('reward_redeemed:'.length).trim();
      return title.isEmpty ? 'Reward Redeemed' : 'Redeemed: $title';
    }
    if (r.startsWith('milestone_')) {
      final id = r.substring('milestone_'.length).trim();
      const labels = {
        '24h': '1 Day Clean Streak',
        '3d': '3 Days Clean Streak',
        '1w': '7 Days Clean Streak',
        '2w': '14 Days Clean Streak',
        '1m': '30 Days Clean Streak',
        '90d': '90 Days Clean Streak',
        '1y': '1 Year Clean Streak',
      };
      return 'Milestone: ${labels[id] ?? id.toUpperCase()}';
    }
    switch (r) {
      case 'habit_positive':
        return 'Positive Habit Logged';
      case 'habit_negative':
        return 'Negative Habit Logged';
      case 'daily_complete':
        return 'Daily Completed';
      case 'daily_uncheck':
        return 'Daily Unchecked';
      case 'daily_missed':
        return 'Daily Missed';
      case 'todo_complete':
        return 'To-Do Completed';
      case 'todo_uncheck':
        return 'To-Do Unchecked';
      case 'v2.5.0_opening_balance':
        return 'Opening Balance';
      default:
        // Graceful fallback: replace underscores and title-case words
        final words = r.replaceAll('_', ' ').split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
        return words
            .map((w) => w.length == 1 ? w.toUpperCase() : '${w[0].toUpperCase()}${w.substring(1)}')
            .join(' ');
    }
  }
}
