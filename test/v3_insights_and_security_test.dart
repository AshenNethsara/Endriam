import 'package:endriam/core/theme/endriam_theme.dart';
import 'package:endriam/domain/calculators/insights_calculator.dart';
import 'package:endriam/domain/calculators/pin_hasher.dart';
import 'package:endriam/domain/entities/v3_entities.dart';
import 'package:endriam/features/progress/v3_progress_screen.dart';
import 'package:endriam/features/security/app_lock_gate.dart';
import 'package:endriam/l10n/generated/app_localizations.dart';
import 'package:endriam/state/v3_recovery_controller.dart';
import 'package:endriam/state/v3_task_controller.dart';
import 'package:endriam/state/v3_security_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InsightsCalculator synthetic datasets', () {
    test('empty dataset reports isEmpty and zero noise', () {
      final map = InsightsCalculator.buildDayStatusMap(reviews: const []);
      final stats = InsightsCalculator.computeStats(
        dayStatusMap: map,
        urgeLogs: const [],
        todayKey: '2026-12-20',
      );
      expect(stats.isEmpty, isTrue);
      expect(stats.isSparse, isTrue);
      expect(stats.cleanRatio30d, 0.0);
      expect(stats.currentCleanStreak, 0);
      expect(stats.peakUrgeHour, isNull);
    });

    test('synthetic 30-day dataset computes exact clean ratio, streaks, and peak urge hour', () {
      final reviews = <EveningReview>[
        // 4 consecutive clean days ending today (Dec 17..20)
        for (final day in [17, 18, 19, 20])
          EveningReview(
            dateKey: '2026-12-$day',
            outcome: ReviewOutcome.clean,
            difficulty: ReviewDifficulty.easy,
            timestampMs: 1,
          ),
        // Dec 16 minor lapse
        const EveningReview(
          dateKey: '2026-12-16',
          outcome: ReviewOutcome.lapse,
          difficulty: ReviewDifficulty.hard,
          timestampMs: 1,
        ),
        // Earlier 5-day clean streak (Dec 10..14)
        for (final day in [10, 11, 12, 13, 14])
          EveningReview(
            dateKey: '2026-12-$day',
            outcome: ReviewOutcome.clean,
            difficulty: ReviewDifficulty.easy,
            timestampMs: 1,
          ),
        // Dec 09 reset
        const EveningReview(
          dateKey: '2026-12-09',
          outcome: ReviewOutcome.reset,
          difficulty: ReviewDifficulty.hard,
          timestampMs: 1,
        ),
      ];

      final urges = [
        UrgeLog(
          id: 'u1',
          breathingCompleted: true,
          timestampMs: DateTime(2026, 12, 18, 22, 15).millisecondsSinceEpoch,
        ),
        UrgeLog(
          id: 'u2',
          breathingCompleted: true,
          timestampMs: DateTime(2026, 12, 19, 22, 40).millisecondsSinceEpoch,
        ),
        UrgeLog(
          id: 'u3',
          breathingCompleted: false,
          timestampMs: DateTime(2026, 12, 20, 14, 10).millisecondsSinceEpoch,
        ),
      ];

      final map = InsightsCalculator.buildDayStatusMap(reviews: reviews);
      final stats = InsightsCalculator.computeStats(
        dayStatusMap: map,
        urgeLogs: urges,
        todayKey: '2026-12-20',
      );

      expect(stats.isEmpty, isFalse);
      expect(stats.isSparse, isFalse);
      expect(stats.cleanDays, 9);
      expect(stats.lapseDays, 1);
      expect(stats.resetDays, 1);
      expect(stats.totalTrackedDays, 11);
      expect(stats.currentCleanStreak, 4);
      expect(stats.bestCleanStreak, 5);
      expect(stats.cleanRatio30d, closeTo(9 / 11, 0.0001));
      expect(stats.totalUrgesLogged, 3);
      expect(stats.urgesWithBreathing, 2);
      expect(stats.peakUrgeHour, 22);
    });
  });

  group('PinHasher security', () {
    test('validates 4-6 digit PINs and verifies salted hashes', () {
      expect(PinHasher.isValidPin('123'), isFalse);
      expect(PinHasher.isValidPin('1234567'), isFalse);
      expect(PinHasher.isValidPin('12ab'), isFalse);
      expect(PinHasher.isValidPin('2580'), isTrue);
      expect(PinHasher.isValidPin('258019'), isTrue);

      final s1 = PinHasher.generateSalt();
      final s2 = PinHasher.generateSalt();
      final h1 = PinHasher.hashPin('2580', s1);
      final h2 = PinHasher.hashPin('2580', s2);

      expect(h1, isNot(equals(h2)));
      expect(PinHasher.verifyPin(candidatePin: '2580', salt: s1, expectedHash: h1), isTrue);
      expect(PinHasher.verifyPin(candidatePin: '0000', salt: s1, expectedHash: h1), isFalse);
    });
  });

  testWidgets('Phase 5 Progress: friendly empty state, dot calendar tap-to-edit, custom-unit savings', (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final todayKey = CalendarDateKey.fromDate(now);
    final recCtrl = V3RecoveryController(
      useDb: false,
      clock: () => now,
      initialState: const V3RecoveryState(),
    );
    final taskCtrl = V3TaskController(
      useDb: false,
      clock: () => now,
      initialState: const V3TaskState(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          v3RecoveryControllerProvider.overrideWith((ref) => recCtrl),
          v3TaskControllerProvider.overrideWith((ref) => taskCtrl),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: EndriamTheme.build(AppThemePreset.obsidian),
          home: const Scaffold(body: V3ProgressScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Friendly empty state & sparse note shown on empty data (no noise)
    expect(find.byKey(const Key('progress_empty_card')), findsOneWidget);
    expect(find.byKey(const Key('dot_calendar_card')), findsOneWidget);

    // 2. Log a Today positive habit -> Calendar automatically classifies today as Clean
    await taskCtrl.saveTask(type: TaskType.habit, title: 'Morning Run', polarity: HabitPolarity.positive);
    await taskCtrl.tapHabit(taskCtrl.state.habits.first.id, positive: true);
    await tester.pumpAndSettle();

    // Tap today on the Monthly Dot Calendar -> opens informative Day Breakdown sheet (no 3-button override)
    final todayTile = find.byKey(Key('cal_day_$todayKey'));
    await tester.ensureVisible(todayTile);
    await tester.tap(todayTile);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dot_calendar_day_breakdown_sheet')), findsOneWidget);
    expect(find.byKey(const Key('btn_cal_set_clean')), findsNothing);
    expect(find.text('Morning Run'), findsOneWidget);
    Navigator.of(tester.element(find.byKey(const Key('dot_calendar_day_breakdown_sheet')))).pop();
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('simple_stats_card')), findsOneWidget);
    expect(find.byKey(const Key('progress_sparse_banner')), findsOneWidget);

    // 3. Multi-Unit Savings Summary renders formatted totals when items exist (configured in Settings)
    await recCtrl.saveSavingsUnit(unitLabel: 'hours', dailyRate: 1.5);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('1.50 hours'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('1.50 hours'), findsOneWidget);
  });

  testWidgets('Phase 5 Security: AppLockGate enforces PIN & FLAG_SECURE toggle', (tester) async {
    var secureFlagState = false;
    final store = InMemorySecureStore();
    final secCtrl = V3SecurityController(
      store: store,
      autoLoad: false,
      applySecureScreenFn: (enabled) async {
        secureFlagState = enabled;
      },
    );

    final setOk = await secCtrl.setPin('4321');
    expect(setOk, isTrue);
    expect(secureFlagState, isTrue);
    secCtrl.lockIfEnabled();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          v3SecurityControllerProvider.overrideWith((ref) => secCtrl),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: EndriamTheme.build(AppThemePreset.obsidian),
          home: const AppLockGate(
            child: Scaffold(body: Center(child: Text('UNLOCKED_CONTENT'))),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Locked screen visible, protected content hidden
    expect(find.byKey(const Key('app_lock_screen')), findsOneWidget);
    expect(find.text('UNLOCKED_CONTENT'), findsNothing);

    // Wrong PIN keeps locked
    await tester.enterText(find.byKey(const Key('field_unlock_pin')), '9999');
    await tester.tap(find.byKey(const Key('btn_unlock_pin')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('app_lock_screen')), findsOneWidget);

    // Correct PIN unlocks
    await tester.enterText(find.byKey(const Key('field_unlock_pin')), '4321');
    await tester.tap(find.byKey(const Key('btn_unlock_pin')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('app_lock_screen')), findsNothing);
    expect(find.text('UNLOCKED_CONTENT'), findsOneWidget);
  });
}
