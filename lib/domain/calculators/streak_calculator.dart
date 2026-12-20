import '../entities/v3_entities.dart';
import 'schedule_engine.dart';

class StreakSummary {
  final int currentStreak;
  final int bestStreak;
  final int totalCompletedDays;

  const StreakSummary({
    required this.currentStreak,
    required this.bestStreak,
    required this.totalCompletedDays,
  });
}

enum DayStatus { none, clean, minorLapse, fullReset }

class CleanRatio30Day {
  final int cleanDays;
  final int minorLapseDays;
  final int fullResetDays;
  final int trackedDays;

  /// Ratio in `[0.0, 1.0]`. Uses `cleanDays / trackedDays` when trackedDays > 0, else `0.0`.
  final double ratio;

  /// Calendar window ratio `cleanDays / windowDays` (default 30).
  final double windowRatio;

  const CleanRatio30Day({
    required this.cleanDays,
    required this.minorLapseDays,
    required this.fullResetDays,
    required this.trackedDays,
    required this.ratio,
    required this.windowRatio,
  });
}

class QuitProgressSummary {
  /// Effective start timestamp of the current uninterrupted run.
  final int activeStreakStartMs;

  /// Current uninterrupted elapsed duration (clamped >= Duration.zero).
  final Duration currentElapsed;

  /// Lifetime clean days (never reset to zero by a Minor Lapse or Full Reset).
  final int lifetimeCleanDays;

  final int minorLapseCount;
  final int fullResetCount;

  const QuitProgressSummary({
    required this.activeStreakStartMs,
    required this.currentElapsed,
    required this.lifetimeCleanDays,
    required this.minorLapseCount,
    required this.fullResetCount,
  });
}

/// Pure Dart Anti-AVE streak and 30-day clean ratio calculator.
class StreakCalculator {
  const StreakCalculator._();

  /// Computes current streak, best streak, and total completed days for a Daily
  /// task with [schedule].
  ///
  /// - Non-due days do NOT break the streak.
  /// - If [todayKey] is due but not yet completed, the streak counts backwards
  ///   from the most recent previous due day (so the streak does not look broken
  ///   in the morning before the user finishes today's task).
  /// - Backdated completions are automatically included because the calculation
  ///   derives purely from the set of completed date keys.
  static StreakSummary calculateDailyStreak({
    required DailySchedule schedule,
    required Set<String> completedDateKeys,
    required String todayKey,
    int maxLookbackDays = 730,
  }) {
    if (completedDateKeys.isEmpty) {
      return const StreakSummary(
        currentStreak: 0,
        bestStreak: 0,
        totalCompletedDays: 0,
      );
    }

    // Filter out future dates beyond todayKey
    final validCompleted = completedDateKeys
        .where((k) => CalendarDateKey.daysBetween(k, todayKey) >= 0)
        .toSet();

    if (validCompleted.isEmpty) {
      return const StreakSummary(
        currentStreak: 0,
        bestStreak: 0,
        totalCompletedDays: 0,
      );
    }

    // 1. Current streak walking backwards from todayKey
    var current = 0;
    var cursor = todayKey;

    if (ScheduleEngine.isDueOn(schedule, cursor)) {
      if (validCompleted.contains(cursor)) {
        current++;
      }
      cursor = CalendarDateKey.addDays(cursor, -1);
    }

    for (var step = 0; step < maxLookbackDays; step++) {
      if (ScheduleEngine.isDueOn(schedule, cursor)) {
        if (validCompleted.contains(cursor)) {
          current++;
        } else {
          break;
        }
      }
      cursor = CalendarDateKey.addDays(cursor, -1);
    }

    // 2. Best streak across earliest completed date .. todayKey
    final sorted = validCompleted.toList()..sort();
    final earliest = sorted.first;
    final totalSpan = CalendarDateKey.daysBetween(earliest, todayKey);
    var best = current;
    var run = 0;
    for (var i = 0; i <= totalSpan; i++) {
      final day = CalendarDateKey.addDays(earliest, i);
      if (ScheduleEngine.isDueOn(schedule, day)) {
        if (validCompleted.contains(day)) {
          run++;
          if (run > best) best = run;
        } else {
          run = 0;
        }
      } else if (validCompleted.contains(day)) {
        // Bonus completion on a non-due day still counts positively without hurting run
        run++;
        if (run > best) best = run;
      }
    }

    return StreakSummary(
      currentStreak: current,
      bestStreak: best,
      totalCompletedDays: validCompleted.length,
    );
  }

  /// Computes the rolling 30-day clean ratio (Anti-AVE metric).
  ///
  /// [dayStatuses] maps `YYYY-MM-DD` to [DayStatus]. A single minor lapse
  /// reduces the ratio only by 1 day rather than erasing the user's month.
  static CleanRatio30Day calculate30DayCleanRatio({
    required Map<String, DayStatus> dayStatuses,
    required String todayKey,
    int windowDays = 30,
  }) {
    final safeWindow = windowDays < 1 ? 30 : windowDays;
    var clean = 0;
    var minorLapse = 0;
    var fullReset = 0;

    for (var i = 0; i < safeWindow; i++) {
      final key = CalendarDateKey.addDays(todayKey, -i);
      final status = dayStatuses[key] ?? DayStatus.none;
      switch (status) {
        case DayStatus.clean:
          clean++;
          break;
        case DayStatus.minorLapse:
          minorLapse++;
          break;
        case DayStatus.fullReset:
          fullReset++;
          break;
        case DayStatus.none:
          break;
      }
    }

    final tracked = clean + minorLapse + fullReset;
    final ratio = tracked == 0 ? 0.0 : clean / tracked;
    final windowRatio = clean / safeWindow;

    return CleanRatio30Day(
      cleanDays: clean,
      minorLapseDays: minorLapse,
      fullResetDays: fullReset,
      trackedDays: tracked,
      ratio: ratio,
      windowRatio: windowRatio,
    );
  }

  /// Evaluates a Quit Timer with Anti-AVE Minor Lapse vs Full Reset semantics:
  /// - [CompletionKind.minorLapse]: records the lapse, does NOT reset
  ///   [activeStreakStartMs] and does NOT erase [lifetimeCleanDays].
  /// - [CompletionKind.fullReset]: moves [activeStreakStartMs] to the reset
  ///   timestamp, while preserving [lifetimeCleanDays] accumulated before it.
  static QuitProgressSummary evaluateQuitProgress({
    required int initialStartMs,
    required int nowMs,
    required List<TaskCompletion> events,
  }) {
    final ordered = List<TaskCompletion>.from(events)
      ..sort((a, b) => a.timestampMs.compareTo(b.timestampMs));

    var activeStart = initialStartMs;
    var minorLapses = 0;
    var fullResets = 0;
    final lapseDateKeys = <String>{};

    for (final e in ordered) {
      if (e.timestampMs < initialStartMs || e.timestampMs > nowMs) continue;
      if (e.kind == CompletionKind.minorLapse) {
        minorLapses++;
        lapseDateKeys.add(e.dateKey);
      } else if (e.kind == CompletionKind.fullReset) {
        fullResets++;
        lapseDateKeys.add(e.dateKey);
        if (e.timestampMs > activeStart) {
          activeStart = e.timestampMs;
        }
      }
    }

    final currentElapsedMs = nowMs > activeStart ? nowMs - activeStart : 0;
    final totalElapsedDays =
        nowMs > initialStartMs ? Duration(milliseconds: nowMs - initialStartMs).inDays : 0;
    final lifetimeClean =
        (totalElapsedDays - lapseDateKeys.length) < 0 ? 0 : (totalElapsedDays - lapseDateKeys.length);

    return QuitProgressSummary(
      activeStreakStartMs: activeStart,
      currentElapsed: Duration(milliseconds: currentElapsedMs),
      lifetimeCleanDays: lifetimeClean,
      minorLapseCount: minorLapses,
      fullResetCount: fullResets,
    );
  }
}
