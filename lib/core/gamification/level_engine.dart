import 'dart:math';

enum RankVibe { zen, neuro, scholar }
enum RewardMode { predictable, milestone, drops }
enum ShopMode { xpOnly, inApp, realLife }
enum MissedDayRule { grace, finch, hp }
enum SlipRule { awareness, reset, hp }

class LevelTierInfo {
  final int tierIndex; // 1..6
  final int minLevel;
  final int? maxLevel;
  final String title;
  final String milestoneLabel;

  const LevelTierInfo({
    required this.tierIndex,
    required this.minLevel,
    required this.maxLevel,
    required this.title,
    required this.milestoneLabel,
  });
}

class LevelEngine {
  /// Non-linear XP curve: XP_needed(L) = round(100 * L^1.35 / 10) * 10
  static int xpNeededForLevel(int level) {
    final safeLevel = max(1, level);
    final raw = 100.0 * pow(safeLevel, 1.35);
    return (raw / 10.0).round() * 10;
  }

  static int tierForLevel(int level) {
    if (level <= 4) return 1;
    if (level <= 9) return 2;
    if (level <= 19) return 3;
    if (level <= 34) return 4;
    if (level <= 49) return 5;
    return 6;
  }

  static List<LevelTierInfo> tiersForVibe(RankVibe vibe) {
    switch (vibe) {
      case RankVibe.zen:
        return const [
          LevelTierInfo(tierIndex: 1, minLevel: 1, maxLevel: 4, title: 'Seeker', milestoneLabel: 'Days 1-14 Spark'),
          LevelTierInfo(tierIndex: 2, minLevel: 5, maxLevel: 9, title: 'Grounded', milestoneLabel: 'Rhythm Building'),
          LevelTierInfo(tierIndex: 3, minLevel: 10, maxLevel: 19, title: 'Steadfast', milestoneLabel: '66-Day Automation'),
          LevelTierInfo(tierIndex: 4, minLevel: 20, maxLevel: 34, title: 'Stillwater', milestoneLabel: 'Deep Calm'),
          LevelTierInfo(tierIndex: 5, minLevel: 35, maxLevel: 49, title: 'Iron Peak', milestoneLabel: 'Unshaken Will'),
          LevelTierInfo(tierIndex: 6, minLevel: 50, maxLevel: null, title: 'Sovereign', milestoneLabel: 'Mastery (Lv.50+)'),
        ];
      case RankVibe.neuro:
        return const [
          LevelTierInfo(tierIndex: 1, minLevel: 1, maxLevel: 4, title: 'Calibrating', milestoneLabel: 'Baseline Lock'),
          LevelTierInfo(tierIndex: 2, minLevel: 5, maxLevel: 9, title: 'Wired', milestoneLabel: 'Circuit Forming'),
          LevelTierInfo(tierIndex: 3, minLevel: 10, maxLevel: 19, title: 'Locked-In', milestoneLabel: 'Prefrontal Control'),
          LevelTierInfo(tierIndex: 4, minLevel: 20, maxLevel: 34, title: 'High-Signal', milestoneLabel: 'Low-Noise Focus'),
          LevelTierInfo(tierIndex: 5, minLevel: 35, maxLevel: 49, title: 'Apex Brake', milestoneLabel: 'Impulse Mastery'),
          LevelTierInfo(tierIndex: 6, minLevel: 50, maxLevel: null, title: 'Synaptic', milestoneLabel: 'Peak Neuroplasticity'),
        ];
      case RankVibe.scholar:
        return const [
          LevelTierInfo(tierIndex: 1, minLevel: 1, maxLevel: 4, title: 'Novice', milestoneLabel: 'First Steps'),
          LevelTierInfo(tierIndex: 2, minLevel: 5, maxLevel: 9, title: 'Apprentice', milestoneLabel: 'Daily Practice'),
          LevelTierInfo(tierIndex: 3, minLevel: 10, maxLevel: 19, title: 'Practitioner', milestoneLabel: 'Steady Craft'),
          LevelTierInfo(tierIndex: 4, minLevel: 20, maxLevel: 34, title: 'Adept', milestoneLabel: 'Refined Discipline'),
          LevelTierInfo(tierIndex: 5, minLevel: 35, maxLevel: 49, title: 'Master', milestoneLabel: 'Deep Command'),
          LevelTierInfo(tierIndex: 6, minLevel: 50, maxLevel: null, title: 'Sage', milestoneLabel: 'Lifelong Mastery'),
        ];
    }
  }

  static LevelTierInfo currentTier(int level, RankVibe vibe) {
    final t = tierForLevel(level);
    return tiersForVibe(vibe).firstWhere((info) => info.tierIndex == t);
  }

  /// Red-Task Anti-Procrastination: +50% XP when overdueDays >= 1 and redTaskEnabled is true
  static int computeHabitXp({
    required int baseXp,
    required int overdueDays,
    required bool redTaskEnabled,
    required RewardMode rewardMode,
    required int currentStreak,
    Random? rng,
  }) {
    var xp = baseXp;
    if (redTaskEnabled && overdueDays >= 1) {
      xp = (xp * 1.5).round();
    }
    if (rewardMode == RewardMode.milestone && currentStreak > 0 && currentStreak % 7 == 0) {
      xp += 15;
    } else if (rewardMode == RewardMode.drops) {
      final r = (rng ?? Random()).nextDouble();
      if (r < 0.25) {
        xp += 12;
      }
    }
    return xp;
  }

  static ({int level, int xp, bool leveledUp}) applyXp({
    required int currentLevel,
    required int currentXp,
    required int deltaXp,
  }) {
    var lvl = max(1, currentLevel);
    var xp = max(0, currentXp + deltaXp);
    var leveledUp = false;
    while (xp >= xpNeededForLevel(lvl)) {
      xp -= xpNeededForLevel(lvl);
      lvl += 1;
      leveledUp = true;
    }
    return (level: lvl, xp: xp, leveledUp: leveledUp);
  }
}
