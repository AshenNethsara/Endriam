import 'package:endriam/domain/calculators/avatar_stage_calculator.dart';
import 'package:endriam/domain/calculators/coin_rules_engine.dart';
import 'package:endriam/domain/calculators/savings_calculator.dart';
import 'package:endriam/domain/calculators/schedule_engine.dart';
import 'package:endriam/domain/calculators/streak_calculator.dart';
import 'package:endriam/domain/entities/v3_entities.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScheduleEngine', () {
    test('daily schedule is due every day including leap day and DST boundaries', () {
      const schedule = DailySchedule.everyDay();
      expect(ScheduleEngine.isDueOn(schedule, '2024-02-29'), isTrue);
      expect(ScheduleEngine.isDueOn(schedule, '2026-03-08'), isTrue); // US DST spring forward
      expect(ScheduleEngine.isDueOn(schedule, '2026-11-01'), isTrue); // US DST fall back
    });

    test('weekdays schedule matches only selected ISO weekdays', () {
      final mwf = DailySchedule.onWeekdays({DateTime.monday, DateTime.wednesday, DateTime.friday});
      // 2026-12-21 is Monday
      expect(ScheduleEngine.isDueOn(mwf, '2026-12-21'), isTrue); // Mon
      expect(ScheduleEngine.isDueOn(mwf, '2026-12-22'), isFalse); // Tue
      expect(ScheduleEngine.isDueOn(mwf, '2026-12-23'), isTrue); // Wed
      expect(ScheduleEngine.isDueOn(mwf, '2026-12-25'), isTrue); // Fri
      expect(ScheduleEngine.isDueOn(mwf, '2026-12-27'), isFalse); // Sun
      expect(ScheduleEngine.nextDueAfter(mwf, '2026-12-25'), '2026-12-28'); // Next Mon
    });

    test('every N days schedule uses DST-safe calendar day arithmetic', () {
      final every3 = DailySchedule.everyNDays(3, anchorDateKey: '2026-03-06');
      expect(ScheduleEngine.isDueOn(every3, '2026-03-05'), isFalse); // Before anchor
      expect(ScheduleEngine.isDueOn(every3, '2026-03-06'), isTrue); // Day 0
      expect(ScheduleEngine.isDueOn(every3, '2026-03-08'), isFalse); // Day 2 (DST day)
      expect(ScheduleEngine.isDueOn(every3, '2026-03-09'), isTrue); // Day 3
      expect(ScheduleEngine.dueDatesInRange(every3, '2026-03-06', '2026-03-15'), [
        '2026-03-06',
        '2026-03-09',
        '2026-03-12',
        '2026-03-15',
      ]);
    });
  });

  group('StreakCalculator & Anti-AVE Clean Ratio', () {
    test('empty history returns zero streak safely', () {
      final result = StreakCalculator.calculateDailyStreak(
        schedule: const DailySchedule.everyDay(),
        completedDateKeys: const {},
        todayKey: '2026-12-20',
      );
      expect(result.currentStreak, 0);
      expect(result.bestStreak, 0);
      expect(result.totalCompletedDays, 0);
    });

    test('today not yet done preserves ongoing streak from yesterday', () {
      final result = StreakCalculator.calculateDailyStreak(
        schedule: const DailySchedule.everyDay(),
        completedDateKeys: {'2026-12-17', '2026-12-18', '2026-12-19'},
        todayKey: '2026-12-20',
      );
      expect(result.currentStreak, 3);
      expect(result.bestStreak, 3);
    });

    test('non-due days on weekday schedule do not break streak', () {
      final mwf = DailySchedule.onWeekdays({DateTime.monday, DateTime.wednesday, DateTime.friday});
      // Mon 2026-12-14, Wed 2026-12-16, Fri 2026-12-18, Mon 2026-12-21
      final result = StreakCalculator.calculateDailyStreak(
        schedule: mwf,
        completedDateKeys: {'2026-12-14', '2026-12-16', '2026-12-18', '2026-12-21'},
        todayKey: '2026-12-21',
      );
      expect(result.currentStreak, 4);
      expect(result.bestStreak, 4);
    });

    test('backdated edit heals a broken streak immediately', () {
      const schedule = DailySchedule.everyDay();
      final beforeEdit = StreakCalculator.calculateDailyStreak(
        schedule: schedule,
        completedDateKeys: {'2026-12-16', '2026-12-17', '2026-12-19', '2026-12-20'},
        todayKey: '2026-12-20',
      );
      expect(beforeEdit.currentStreak, 2);

      // User backdates 2026-12-18
      final afterEdit = StreakCalculator.calculateDailyStreak(
        schedule: schedule,
        completedDateKeys: {'2026-12-16', '2026-12-17', '2026-12-18', '2026-12-19', '2026-12-20'},
        todayKey: '2026-12-20',
      );
      expect(afterEdit.currentStreak, 5);
      expect(afterEdit.bestStreak, 5);
    });

    test('30-day clean ratio handles empty history and single Minor Lapse (Anti-AVE)', () {
      final empty = StreakCalculator.calculate30DayCleanRatio(
        dayStatuses: const {},
        todayKey: '2026-12-20',
      );
      expect(empty.trackedDays, 0);
      expect(empty.ratio, 0.0);

      final statuses = <String, DayStatus>{};
      for (var i = 0; i < 30; i++) {
        final key = CalendarDateKey.addDays('2026-12-20', -i);
        statuses[key] = i == 5 ? DayStatus.minorLapse : DayStatus.clean;
      }
      // Older day outside 30-day window should be ignored
      statuses[CalendarDateKey.addDays('2026-12-20', -31)] = DayStatus.fullReset;

      final res = StreakCalculator.calculate30DayCleanRatio(
        dayStatuses: statuses,
        todayKey: '2026-12-20',
      );
      expect(res.cleanDays, 29);
      expect(res.minorLapseDays, 1);
      expect(res.fullResetDays, 0);
      expect(res.trackedDays, 30);
      expect(res.ratio, closeTo(29 / 30, 0.0001));
    });

    test('Quit Timer: Minor Lapse keeps timer running; Full Reset preserves lifetime clean days', () {
      final start = DateTime.utc(2026, 11, 1).millisecondsSinceEpoch;
      final day15 = DateTime.utc(2026, 11, 16).millisecondsSinceEpoch;
      final day20 = DateTime.utc(2026, 11, 21).millisecondsSinceEpoch;
      final now = DateTime.utc(2026, 12, 1).millisecondsSinceEpoch; // 30 days after start

      // Case 1: Minor Lapse on day 15 does not reset active streak start
      final withMinorLapse = StreakCalculator.evaluateQuitProgress(
        initialStartMs: start,
        nowMs: now,
        events: [
          TaskCompletion(
            id: 'c1',
            taskId: 'q1',
            dateKey: '2026-11-16',
            kind: CompletionKind.minorLapse,
            timestampMs: day15,
          ),
        ],
      );
      expect(withMinorLapse.activeStreakStartMs, start);
      expect(withMinorLapse.currentElapsed.inDays, 30);
      expect(withMinorLapse.lifetimeCleanDays, 29);
      expect(withMinorLapse.minorLapseCount, 1);

      // Case 2: Full Reset on day 20 resets active timer to day 20, but preserves 28 lifetime clean days
      final withFullReset = StreakCalculator.evaluateQuitProgress(
        initialStartMs: start,
        nowMs: now,
        events: [
          TaskCompletion(
            id: 'c1',
            taskId: 'q1',
            dateKey: '2026-11-16',
            kind: CompletionKind.minorLapse,
            timestampMs: day15,
          ),
          TaskCompletion(
            id: 'c2',
            taskId: 'q1',
            dateKey: '2026-11-21',
            kind: CompletionKind.fullReset,
            timestampMs: day20,
          ),
        ],
      );
      expect(withFullReset.activeStreakStartMs, day20);
      expect(withFullReset.currentElapsed.inDays, 10);
      expect(withFullReset.lifetimeCleanDays, 28);
      expect(withFullReset.fullResetCount, 1);
    });
  });

  group('CoinRulesEngine', () {
    test('default earn +10, miss -3, floor strictly at 0, penalty can be set to 0', () {
      const defaults = CoinRulesConfig();
      expect(CoinRulesEngine.coinsForCompletion(defaults), 10);
      expect(CoinRulesEngine.coinsForMiss(defaults), -3);
      expect(CoinRulesEngine.applyDelta(2, -3), 0); // Never negative
      expect(CoinRulesEngine.applyDelta(0, -10), 0);
      expect(CoinRulesEngine.applyDelta(15, 10), 25);

      const zeroPenalty = CoinRulesConfig(earnPerTask: 15, penaltyPerMiss: 0, negativeHabitPenalty: 0);
      expect(CoinRulesEngine.coinsForMiss(zeroPenalty), 0);
      expect(CoinRulesEngine.coinsForNegativeHabit(zeroPenalty), 0);
    });

    test('spendCoins rejects unaffordable reward without mutating balance', () {
      final denied = CoinRulesEngine.spendCoins(50, 75);
      expect(denied.success, isFalse);
      expect(denied.newBalance, 50);

      final ok = CoinRulesEngine.spendCoins(100, 75);
      expect(ok.success, isTrue);
      expect(ok.newBalance, 25);
    });

    test('pendingMilestones returns only newly reached tiers (24h..1y) once', () {
      final first = CoinRulesEngine.pendingMilestones(
        elapsed: const Duration(days: 8),
        alreadyAwardedIds: const {},
      );
      expect(first.map((m) => m.id).toList(), ['24h', '3d', '1w']);

      final second = CoinRulesEngine.pendingMilestones(
        elapsed: const Duration(days: 15),
        alreadyAwardedIds: {'24h', '3d', '1w'},
      );
      expect(second.map((m) => m.id).toList(), ['2w']);
    });
  });

  group('AvatarStageCalculator', () {
    test('progresses across 5 stages and never regresses', () {
      expect(AvatarStageCalculator.evaluate(0).stage, AvatarStage.seed);
      expect(AvatarStageCalculator.evaluate(5).stage, AvatarStage.sprout);
      expect(AvatarStageCalculator.evaluate(20).stage, AvatarStage.sapling);
      expect(AvatarStageCalculator.evaluate(50).stage, AvatarStage.youngTree);
      final maxStage = AvatarStageCalculator.evaluate(100);
      expect(maxStage.stage, AvatarStage.strongTree);
      expect(maxStage.nextStageThreshold, isNull);
      expect(maxStage.progressToNext, 1.0);

      // Negative points are safely clamped to seed
      expect(AvatarStageCalculator.evaluate(-10).stage, AvatarStage.seed);
    });
  });

  group('SavingsCalculator', () {
    test('calculates savings using custom unit label with no fixed currency', () {
      final est = SavingsCalculator.calculate(
        elapsed: const Duration(days: 10),
        dailyRate: 1.5,
        unitLabel: 'hours',
      );
      expect(est.totalSaved, closeTo(15.0, 0.001));
      expect(est.weeklyProjected, closeTo(10.5, 0.001));
      expect(est.monthlyProjected, closeTo(45.0, 0.001));
      expect(est.yearlyProjected, closeTo(547.5, 0.001));
      expect(est.formatAmount(est.totalSaved), '15 hours');

      final negative = SavingsCalculator.calculate(
        elapsed: const Duration(days: -5),
        dailyRate: 10,
        unitLabel: 'LKR',
      );
      expect(negative.totalSaved, 0.0);
    });
  });
}
