import '../entities/v3_entities.dart';

enum CalendarDayStatus { none, clean, lapse, reset }

class DayActivityItem {
  final String title;
  final String kindLabel;
  final bool isPositive;
  final int deltaCoins;
  final int timestampMs;

  const DayActivityItem({
    required this.title,
    required this.kindLabel,
    required this.isPositive,
    required this.deltaCoins,
    required this.timestampMs,
  });
}

class DaySummary {
  final String dateKey;
  final int habitPositiveCount;
  final int habitNegativeCount;
  final int dailiesDoneCount;
  final int dailiesMissedCount;
  final int todosDoneCount;
  final CalendarDayStatus status;
  final List<DayActivityItem> items;

  const DaySummary({
    required this.dateKey,
    this.habitPositiveCount = 0,
    this.habitNegativeCount = 0,
    this.dailiesDoneCount = 0,
    this.dailiesMissedCount = 0,
    this.todosDoneCount = 0,
    this.status = CalendarDayStatus.none,
    this.items = const [],
  });

  int get positiveTotal => habitPositiveCount + dailiesDoneCount + todosDoneCount;
  int get negativeTotal => habitNegativeCount + dailiesMissedCount;
  bool get isEmpty => positiveTotal == 0 && negativeTotal == 0 && items.isEmpty;
}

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

/// Pure Dart calculator for Progress insights:
/// - Automatic Monthly Dot Calendar day statuses derived from ALL Today tab inputs
/// - Per-day activity breakdowns for tapping any date
/// - 4-week Consistency Heatmap completion ratios
/// - 30-day clean ratio & streaks
class InsightsCalculator {
  const InsightsCalculator._();

  /// Aggregates EVERY logged Today-tab input (`habit` +/-, `daily` done/missed, `todo` done)
  /// per calendar day (`YYYY-MM-DD`) and automatically classifies each day:
  /// - Only positive inputs (`pos > 0 && neg == 0`) -> `CalendarDayStatus.clean` (Strong Day)
  /// - Both positive & negative (`pos > 0 && neg > 0`) -> `CalendarDayStatus.lapse` (Mixed Day)
  /// - Only negative inputs (`pos == 0 && neg > 0`) -> `CalendarDayStatus.reset` (Off-Track Day)
  /// - No logged inputs -> `CalendarDayStatus.none`
  static Map<String, DaySummary> buildDaySummaries({
    required List<TaskCompletion> completions,
    required List<EndriamTask> tasks,
    List<CoinLedgerEntry> coinLedger = const [],
    List<EveningReview> legacyReviews = const [],
  }) {
    final taskById = {for (final t in tasks) t.id: t};
    final posHabit = <String, int>{};
    final negHabit = <String, int>{};
    final dailyDone = <String, int>{};
    final dailyMiss = <String, int>{};
    final todoDone = <String, int>{};
    final itemsByDay = <String, List<DayActivityItem>>{};
    final todoCompletionKeys = <String>{};

    for (final c in completions) {
      final key = c.dateKey;
      final task = taskById[c.taskId];
      final title = task?.title ?? 'Task';
      final list = itemsByDay.putIfAbsent(key, () => <DayActivityItem>[]);

      switch (c.kind) {
        case CompletionKind.positiveTap:
          posHabit[key] = (posHabit[key] ?? 0) + 1;
          list.add(DayActivityItem(
            title: title,
            kindLabel: 'Positive Habit',
            isPositive: true,
            deltaCoins: c.deltaCoins,
            timestampMs: c.timestampMs,
          ));
        case CompletionKind.negativeTap:
          negHabit[key] = (negHabit[key] ?? 0) + 1;
          list.add(DayActivityItem(
            title: title,
            kindLabel: 'Negative Habit',
            isPositive: false,
            deltaCoins: c.deltaCoins,
            timestampMs: c.timestampMs,
          ));
        case CompletionKind.complete:
          if (task?.type == TaskType.todo) {
            todoDone[key] = (todoDone[key] ?? 0) + 1;
            todoCompletionKeys.add('${c.taskId}::$key');
            list.add(DayActivityItem(
              title: title,
              kindLabel: 'To-Do Completed',
              isPositive: true,
              deltaCoins: c.deltaCoins,
              timestampMs: c.timestampMs,
            ));
          } else {
            dailyDone[key] = (dailyDone[key] ?? 0) + 1;
            list.add(DayActivityItem(
              title: title,
              kindLabel: 'Daily Completed',
              isPositive: true,
              deltaCoins: c.deltaCoins,
              timestampMs: c.timestampMs,
            ));
          }
        case CompletionKind.missed:
          dailyMiss[key] = (dailyMiss[key] ?? 0) + 1;
          list.add(DayActivityItem(
            title: title,
            kindLabel: 'Daily Missed',
            isPositive: false,
            deltaCoins: c.deltaCoins,
            timestampMs: c.timestampMs,
          ));
        case CompletionKind.minorLapse:
          negHabit[key] = (negHabit[key] ?? 0) + 1;
          list.add(DayActivityItem(
            title: title,
            kindLabel: 'Minor Lapse',
            isPositive: false,
            deltaCoins: c.deltaCoins,
            timestampMs: c.timestampMs,
          ));
        case CompletionKind.fullReset:
          negHabit[key] = (negHabit[key] ?? 0) + 1;
          list.add(DayActivityItem(
            title: title,
            kindLabel: 'Reset',
            isPositive: false,
            deltaCoins: c.deltaCoins,
            timestampMs: c.timestampMs,
          ));
      }
    }

    // Backfill historical To-Do completions recorded in coinLedger before v3.5.0
    final uncheckedTodoKeys = <String>{};
    for (final e in coinLedger) {
      if (e.reason == 'todo_uncheck' && e.referenceId != null) {
        final dk = CalendarDateKey.fromDate(DateTime.fromMillisecondsSinceEpoch(e.timestampMs));
        uncheckedTodoKeys.add('${e.referenceId}::$dk');
      }
    }
    for (final e in coinLedger) {
      if (e.reason == 'todo_complete' && e.referenceId != null) {
        final dk = CalendarDateKey.fromDate(DateTime.fromMillisecondsSinceEpoch(e.timestampMs));
        final dedup = '${e.referenceId}::$dk';
        if (todoCompletionKeys.contains(dedup) || uncheckedTodoKeys.contains(dedup)) continue;
        todoCompletionKeys.add(dedup);
        final title = taskById[e.referenceId!]?.title ?? 'To-Do';
        todoDone[dk] = (todoDone[dk] ?? 0) + 1;
        itemsByDay.putIfAbsent(dk, () => <DayActivityItem>[]).add(DayActivityItem(
              title: title,
              kindLabel: 'To-Do Completed',
              isPositive: true,
              deltaCoins: e.amount,
              timestampMs: e.timestampMs,
            ));
      }
    }

    final allKeys = <String>{
      ...posHabit.keys,
      ...negHabit.keys,
      ...dailyDone.keys,
      ...dailyMiss.keys,
      ...todoDone.keys,
      for (final r in legacyReviews) r.dateKey,
    };

    final legacyByKey = {for (final r in legacyReviews) r.dateKey: r};
    final result = <String, DaySummary>{};

    for (final key in allKeys) {
      final hp = posHabit[key] ?? 0;
      final hn = negHabit[key] ?? 0;
      final dd = dailyDone[key] ?? 0;
      final dm = dailyMiss[key] ?? 0;
      final td = todoDone[key] ?? 0;
      final pos = hp + dd + td;
      final neg = hn + dm;

      CalendarDayStatus status;
      if (pos > 0 && neg == 0) {
        status = CalendarDayStatus.clean;
      } else if (pos > 0 && neg > 0) {
        status = CalendarDayStatus.lapse;
      } else if (pos == 0 && neg > 0) {
        status = CalendarDayStatus.reset;
      } else if (legacyByKey.containsKey(key)) {
        status = switch (legacyByKey[key]!.outcome) {
          ReviewOutcome.clean => CalendarDayStatus.clean,
          ReviewOutcome.lapse => CalendarDayStatus.lapse,
          ReviewOutcome.reset => CalendarDayStatus.reset,
        };
      } else {
        status = CalendarDayStatus.none;
      }

      final dayItems = List<DayActivityItem>.from(itemsByDay[key] ?? const [])
        ..sort((a, b) => b.timestampMs.compareTo(a.timestampMs));

      result[key] = DaySummary(
        dateKey: key,
        habitPositiveCount: hp,
        habitNegativeCount: hn,
        dailiesDoneCount: dd,
        dailiesMissedCount: dm,
        todosDoneCount: td,
        status: status,
        items: dayItems,
      );
    }

    return result;
  }

  /// Convenience projection for [CalendarDayStatus] map.
  /// Combines Today completions (primary) with legacy reviews as fallback.
  static Map<String, CalendarDayStatus> buildDayStatusMap({
    List<EveningReview> reviews = const [],
    List<TaskCompletion> completions = const [],
    List<EndriamTask> tasks = const [],
    List<CoinLedgerEntry> coinLedger = const [],
  }) {
    final summaries = buildDaySummaries(
      completions: completions,
      tasks: tasks,
      coinLedger: coinLedger,
      legacyReviews: reviews,
    );
    return {
      for (final e in summaries.entries)
        if (e.value.status != CalendarDayStatus.none) e.key: e.value.status,
    };
  }

  /// Computes a 0.0..1.0 daily activity intensity ratio for each day in a 28-day
  /// heatmap window from v3 Today completions.
  static Map<String, double> buildHeatmapRatios({
    required List<TaskCompletion> completions,
    required List<EndriamTask> tasks,
    List<CoinLedgerEntry> coinLedger = const [],
  }) {
    final summaries = buildDaySummaries(
      completions: completions,
      tasks: tasks,
      coinLedger: coinLedger,
    );
    final activeDailyCount = tasks.where((t) => !t.archived && t.type == TaskType.daily).length;
    final baseline = activeDailyCount > 0 ? activeDailyCount : 3;

    final ratios = <String, double>{};
    for (final entry in summaries.entries) {
      final pos = entry.value.positiveTotal;
      if (pos <= 0) {
        ratios[entry.key] = 0.0;
      } else {
        ratios[entry.key] = (pos / baseline).clamp(0.25, 1.0);
      }
    }
    return ratios;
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

    var currentStreak = 0;
    var cursor = todayKey;
    if (dayStatusMap[todayKey] == null || dayStatusMap[todayKey] == CalendarDayStatus.none) {
      cursor = CalendarDateKey.addDays(todayKey, -1);
    }
    while (dayStatusMap[cursor] == CalendarDayStatus.clean) {
      currentStreak++;
      cursor = CalendarDateKey.addDays(cursor, -1);
    }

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
