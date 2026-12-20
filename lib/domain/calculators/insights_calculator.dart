import '../entities/v3_entities.dart';

enum CalendarDayStatus { none, clean, lapse, reset }

class SimpleInsightsStats {
  final int totalTrackedDays;
  final int cleanDays;
  final int lapseDays;
  final int resetDays;
  final int currentCleanStreak;
  final int bestCleanStreak;
  final double cleanRatio30d;
  final int trackedDays30d;
  final int totalUrgesLogged;
  final int urgesWithBreathing;
  final int? peakUrgeHour;

  const SimpleInsightsStats({
    required this.totalTrackedDays,
    required this.cleanDays,
    required this.lapseDays,
    required this.resetDays,
    required this.currentCleanStreak,
    required this.bestCleanStreak,
    required this.cleanRatio30d,
    required this.trackedDays30d,
    required this.totalUrgesLogged,
    required this.urgesWithBreathing,
    required this.peakUrgeHour,
  });

  bool get isEmpty => totalTrackedDays == 0 && totalUrgesLogged == 0;
  bool get isSparse => totalTrackedDays < 3 && totalUrgesLogged < 3;
}

/// Pure Dart calculator for Phase 5 Progress insights:
/// - Monthly Dot Calendar day statuses (Clean / Lapse / Reset)
/// - 30-day clean ratio & streaks
/// - Simple statistics with safe empty/sparse handling.
class InsightsCalculator {
  const InsightsCalculator._();

  /// Builds a dateKey (`YYYY-MM-DD`) -> [CalendarDayStatus] map by combining:
  /// 1. Explicit [EveningReview] entries (highest priority — supports tap-to-edit).
  /// 2. Task completions (`fullReset` -> reset, `minorLapse` -> lapse, `complete`/`positiveTap` -> clean)
  ///    for days that don't have an explicit evening review yet.
  static Map<String, CalendarDayStatus> buildDayStatusMap({
    required List<EveningReview> reviews,
    List<TaskCompletion> completions = const [],
  }) {
    final map = <String, CalendarDayStatus>{};

    // Pass 1: infer from task completions (lowest priority)
    for (final c in completions) {
      final key = c.dateKey;
      final existing = map[key] ?? CalendarDayStatus.none;
      if (c.kind == CompletionKind.fullReset) {
        map[key] = CalendarDayStatus.reset;
      } else if (c.kind == CompletionKind.minorLapse && existing != CalendarDayStatus.reset) {
        map[key] = CalendarDayStatus.lapse;
      } else if ((c.kind == CompletionKind.complete || c.kind == CompletionKind.positiveTap) &&
          existing == CalendarDayStatus.none) {
        map[key] = CalendarDayStatus.clean;
      }
    }

    // Pass 2: explicit EveningReview entries override inferred completions
    for (final r in reviews) {
      map[r.dateKey] = switch (r.outcome) {
        ReviewOutcome.clean => CalendarDayStatus.clean,
        ReviewOutcome.lapse => CalendarDayStatus.lapse,
        ReviewOutcome.reset => CalendarDayStatus.reset,
      };
    }

    return map;
  }

  /// Computes clean-day streaks, 30-day clean ratio, and urge statistics.
  static SimpleInsightsStats computeStats({
    required Map<String, CalendarDayStatus> dayStatusMap,
    required List<UrgeLog> urgeLogs,
    required String todayKey,
  }) {
    var cleanDays = 0;
    var lapseDays = 0;
    var resetDays = 0;

    for (final status in dayStatusMap.values) {
      switch (status) {
        case CalendarDayStatus.clean:
          cleanDays++;
        case CalendarDayStatus.lapse:
          lapseDays++;
        case CalendarDayStatus.reset:
          resetDays++;
        case CalendarDayStatus.none:
          break;
      }
    }

    // 30-day window ending on todayKey (inclusive: 30 days)
    var tracked30 = 0;
    var clean30 = 0;
    for (var i = 0; i < 30; i++) {
      final key = CalendarDateKey.addDays(todayKey, -i);
      final st = dayStatusMap[key];
      if (st != null && st != CalendarDayStatus.none) {
        tracked30++;
        if (st == CalendarDayStatus.clean) clean30++;
      }
    }
    final cleanRatio30d = tracked30 == 0 ? 0.0 : (clean30 / tracked30);

    // Current clean streak (walking backward from today; if today has no entry yet, start from yesterday)
    var currentStreak = 0;
    var cursor = todayKey;
    if (dayStatusMap[todayKey] == null || dayStatusMap[todayKey] == CalendarDayStatus.none) {
      cursor = CalendarDateKey.addDays(todayKey, -1);
    }
    while (dayStatusMap[cursor] == CalendarDayStatus.clean) {
      currentStreak++;
      cursor = CalendarDateKey.addDays(cursor, -1);
    }

    // Best clean streak across all recorded dates
    final sortedCleanKeys = dayStatusMap.entries
        .where((e) => e.value == CalendarDayStatus.clean)
        .map((e) => e.key)
        .toList()
      ..sort();

    var bestStreak = 0;
    var run = 0;
    String? prevKey;
    for (final key in sortedCleanKeys) {
      if (prevKey != null && CalendarDateKey.daysBetween(prevKey, key) == 1) {
        run++;
      } else {
        run = 1;
      }
      if (run > bestStreak) bestStreak = run;
      prevKey = key;
    }

    // Urge log summary
    var breathingDone = 0;
    final hourCounts = <int, int>{};
    for (final u in urgeLogs) {
      if (u.breathingCompleted) breathingDone++;
      final dt = DateTime.fromMillisecondsSinceEpoch(u.timestampMs);
      hourCounts[dt.hour] = (hourCounts[dt.hour] ?? 0) + 1;
    }

    int? peakHour;
    if (urgeLogs.length >= 2 && hourCounts.isNotEmpty) {
      var maxCount = -1;
      for (final entry in hourCounts.entries) {
        if (entry.value > maxCount || (entry.value == maxCount && (peakHour == null || entry.key < peakHour))) {
          maxCount = entry.value;
          peakHour = entry.key;
        }
      }
    }

    return SimpleInsightsStats(
      totalTrackedDays: cleanDays + lapseDays + resetDays,
      cleanDays: cleanDays,
      lapseDays: lapseDays,
      resetDays: resetDays,
      currentCleanStreak: currentStreak,
      bestCleanStreak: bestStreak,
      cleanRatio30d: cleanRatio30d,
      trackedDays30d: tracked30,
      totalUrgesLogged: urgeLogs.length,
      urgesWithBreathing: breathingDone,
      peakUrgeHour: peakHour,
    );
  }
}
