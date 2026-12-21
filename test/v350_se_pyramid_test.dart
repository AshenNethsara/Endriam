import 'dart:io';
import 'dart:ui' as ui;

import 'package:endriam/core/theme/endriam_theme.dart';
import 'package:endriam/core/widgets/endriam_emblems.dart';
import 'package:endriam/core/widgets/endriam_icons.dart';
import 'package:endriam/data/db/app_database.dart';
import 'package:endriam/data/models/models.dart';
import 'package:endriam/data/repositories/backup_repository.dart';
import 'package:endriam/domain/calculators/app_update_calculator.dart';
import 'package:endriam/domain/calculators/coin_rules_engine.dart';
import 'package:endriam/domain/calculators/insights_calculator.dart';
import 'package:endriam/domain/calculators/savings_calculator.dart';
import 'package:endriam/domain/entities/v3_entities.dart';
import 'package:endriam/features/progress/v3_progress_screen.dart';
import 'package:endriam/features/settings/settings_screen.dart';
import 'package:endriam/features/shell/app_shell.dart';
import 'package:endriam/features/today/v3_today_screen.dart';
import 'package:endriam/l10n/generated/app_localizations.dart';
import 'package:endriam/state/app_providers.dart';
import 'package:endriam/state/v3_recovery_controller.dart';
import 'package:endriam/state/v3_task_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  // =========================================================================
  // LAYER 1: UNIT TESTS
  // =========================================================================
  group('1. Unit Tests (Pure Calculators & Codecs)', () {
    test('CoinRulesEngine.formatLedgerReason eliminates all raw underscores', () {
      const reasons = [
        'habit_positive',
        'habit_negative',
        'daily_complete',
        'daily_uncheck',
        'daily_missed',
        'todo_complete',
        'todo_uncheck',
        'reward_redeem',
        'milestone_24h',
        'milestone_7d',
        'custom_some_reason',
      ];
      for (final r in reasons) {
        final formatted = CoinRulesEngine.formatLedgerReason(r);
        expect(formatted.contains('_'), isFalse, reason: 'Raw underscore leaked for $r -> $formatted');
        expect(formatted.trim(), isNotEmpty);
      }
      expect(CoinRulesEngine.formatLedgerReason('habit_positive'), 'Positive Habit Logged');
      expect(CoinRulesEngine.formatLedgerReason('daily_complete'), 'Daily Completed');
      expect(CoinRulesEngine.formatLedgerReason('todo_complete'), 'To-Do Completed');
    });

    test('InsightsCalculator.buildDaySummaries auto-classifies positive, mixed, negative, and To-Do days', () {
      final tasks = [
        EndriamTask(
          id: 'h1',
          type: TaskType.habit,
          title: 'Deep Focus',
          polarity: HabitPolarity.both,
          createdAtMs: 1,
          updatedAtMs: 1,
        ),
        EndriamTask(
          id: 'd1',
          type: TaskType.daily,
          title: 'Morning Walk',
          createdAtMs: 1,
          updatedAtMs: 1,
        ),
        EndriamTask(
          id: 't1',
          type: TaskType.todo,
          title: 'Submit Report',
          createdAtMs: 1,
          updatedAtMs: 1,
        ),
      ];
      final completions = [
        // Day 1: positive only -> Clean
        TaskCompletion(id: 'c1', taskId: 'h1', dateKey: '2026-12-17', timestampMs: 1000, kind: CompletionKind.positiveTap),
        TaskCompletion(id: 'c2', taskId: 'd1', dateKey: '2026-12-17', timestampMs: 2000, kind: CompletionKind.complete),
        // Day 2: positive + negative -> Lapse (Mixed)
        TaskCompletion(id: 'c3', taskId: 'h1', dateKey: '2026-12-18', timestampMs: 3000, kind: CompletionKind.positiveTap),
        TaskCompletion(id: 'c4', taskId: 'h1', dateKey: '2026-12-18', timestampMs: 4000, kind: CompletionKind.negativeTap),
        // Day 3: negative only -> Reset (Challenging)
        TaskCompletion(id: 'c5', taskId: 'h1', dateKey: '2026-12-19', timestampMs: 5000, kind: CompletionKind.negativeTap),
        // Day 4: To-Do completion only -> Clean
        TaskCompletion(id: 'c6', taskId: 't1', dateKey: '2026-12-20', timestampMs: 6000, kind: CompletionKind.complete),
      ];

      final summaries = InsightsCalculator.buildDaySummaries(
        completions: completions,
        tasks: tasks,
        legacyReviews: const [],
        coinLedger: const [],
      );

      expect(summaries['2026-12-17']?.status, CalendarDayStatus.clean);
      expect(summaries['2026-12-17']?.positiveTotal, 2);
      expect(summaries['2026-12-18']?.status, CalendarDayStatus.lapse);
      expect(summaries['2026-12-18']?.positiveTotal, 1);
      expect(summaries['2026-12-18']?.negativeTotal, 1);
      expect(summaries['2026-12-19']?.status, CalendarDayStatus.reset);
      expect(summaries['2026-12-19']?.negativeTotal, 1);
      expect(summaries['2026-12-20']?.status, CalendarDayStatus.clean);
      expect(summaries['2026-12-20']?.todosDoneCount, 1);

      final ratios = InsightsCalculator.buildHeatmapRatios(
        completions: completions,
        tasks: tasks,
        coinLedger: const [],
      );
      expect(ratios['2026-12-17'], greaterThan(0.5));
      expect(ratios['2026-12-18'], greaterThan(0.0));
      expect(ratios['2026-12-19'], 0.0);
      expect(ratios['2026-12-20'], greaterThan(0.0));
    });

    test('AppUpdateCalculator prioritizes 64-bit arm64-v8a over armeabi-v7a and universal', () {
      expect(AppUpdateCalculator.normalizeAbi('ARM64_V8A'), 'arm64-v8a');
      expect(AppUpdateCalculator.normalizeAbi('aarch64'), 'arm64-v8a');
      expect(AppUpdateCalculator.normalizeAbi('armeabi_v7a'), 'armeabi-v7a');

      const assets = [
        ReleaseAssetInfo(name: 'Endriam-v3.5.0-universal.apk', downloadUrl: 'https://example.com/universal.apk', sizeBytes: 15000000),
        ReleaseAssetInfo(name: 'Endriam-v3.5.0-armeabi-v7a.apk', downloadUrl: 'https://example.com/v7a.apk', sizeBytes: 10000000),
        ReleaseAssetInfo(name: 'Endriam-v3.5.0-arm64-v8a.apk', downloadUrl: 'https://example.com/v8a.apk', sizeBytes: 11000000),
      ];

      // 64-bit device reporting multiple ABIs -> MUST pick arm64-v8a, never universal
      final picked64 = AppUpdateCalculator.selectBestApkAsset(
        assets,
        'armeabi-v7a',
        supportedAbis: const ['armeabi-v7a', 'arm64-v8a'],
      );
      expect(picked64?.name, 'Endriam-v3.5.0-arm64-v8a.apk');

      // 64-bit device with aarch64 alias -> MUST pick arm64-v8a
      final pickedAlias = AppUpdateCalculator.selectBestApkAsset(
        assets,
        'aarch64',
        supportedAbis: const ['aarch64'],
      );
      expect(pickedAlias?.name, 'Endriam-v3.5.0-arm64-v8a.apk');

      // 32-bit device -> picks armeabi-v7a
      final picked32 = AppUpdateCalculator.selectBestApkAsset(
        assets,
        'armeabi-v7a',
        supportedAbis: const ['armeabi-v7a', 'armeabi'],
      );
      expect(picked32?.name, 'Endriam-v3.5.0-armeabi-v7a.apk');

      // Unknown ABI -> falls back to universal
      final pickedFallback = AppUpdateCalculator.selectBestApkAsset(
        assets,
        'riscv64',
        supportedAbis: const ['riscv64'],
      );
      expect(pickedFallback?.name, 'Endriam-v3.5.0-universal.apk');
    });

    test('SettingsBackupCodec preserves all Settings and bookmarked quotes cleanly', () async {
      SharedPreferences.setMockInitialValues({
        'theme': AppThemePreset.obsidian.index,
        'heatmapStyle': HeatmapStyle.thermalWarm.index,
        'badgeStyle': BadgeVisualStyle.flat.index,
        'englishFontScale': 1.15,
        'sinhalaFontScale': 1.25,
        'restMode': true,
        'bookmarked_master_quotes': ['q1', 'q42'],
      });
      final exported = await SettingsBackupCodec.exportPreferences();
      expect(exported['heatmapStyle'], HeatmapStyle.thermalWarm.index);
      expect(exported['badgeStyle'], BadgeVisualStyle.flat.index);
      expect(exported['bookmarked_master_quotes'], ['q1', 'q42']);

      // Restore onto fresh device in replace mode
      SharedPreferences.setMockInitialValues({
        'heatmapStyle': HeatmapStyle.grid.index,
        'bookmarked_master_quotes': ['q99'],
      });
      await SettingsBackupCodec.restorePreferences(exported, mode: RestoreMode.replace);
      final freshPrefs = await SharedPreferences.getInstance();
      expect(freshPrefs.getInt('heatmapStyle'), HeatmapStyle.thermalWarm.index);
      expect(freshPrefs.getInt('badgeStyle'), BadgeVisualStyle.flat.index);
      expect(freshPrefs.getStringList('bookmarked_master_quotes'), ['q1', 'q42']);

      // Merge mode unions bookmarked quotes
      await freshPrefs.setStringList('bookmarked_master_quotes', ['q99']);
      await SettingsBackupCodec.restorePreferences(exported, mode: RestoreMode.merge);
      final mergedBookmarks = freshPrefs.getStringList('bookmarked_master_quotes') ?? [];
      expect(mergedBookmarks, containsAll(['q99', 'q1', 'q42']));
    });
  });

  // =========================================================================
  // LAYER 2: INTEGRATION TESTS
  // =========================================================================
  group('2. Integration Tests (Controllers, DB, Backup & Input-to-Logic Chains)', () {
    test('Full JSON Backup & Restore preserves SQLite data + all SharedPreferences Settings', () async {
      final tmpDir = await Directory.systemTemp.createTemp('endriam_v350_backup_');
      try {
        SharedPreferences.setMockInitialValues({
          'heatmapStyle': HeatmapStyle.intensityBars.index,
          'badgeStyle': BadgeVisualStyle.enamel.index,
          'bookmarked_master_quotes': ['mq_10', 'mq_20'],
        });
        final dbA = await AppDatabase.openAtPath('${tmpDir.path}/a.db');
        final dbB = await AppDatabase.openAtPath('${tmpDir.path}/b.db');
        final repoA = LocalJsonBackupRepository(dbA);
        final repoB = LocalJsonBackupRepository(dbB);

        final snapshot = await repoA.exportFullSnapshot();
        expect(snapshot['app_settings'], isA<Map<String, dynamic>>());
        expect((snapshot['app_settings'] as Map<String, dynamic>)['heatmapStyle'], HeatmapStyle.intensityBars.index);

        // Reset prefs to defaults, then restore full snapshot into B
        SharedPreferences.setMockInitialValues({
          'heatmapStyle': HeatmapStyle.grid.index,
          'badgeStyle': BadgeVisualStyle.engraved.index,
        });
        await repoB.restoreFullSnapshot(snapshot, mode: RestoreMode.replace);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getInt('heatmapStyle'), HeatmapStyle.intensityBars.index);
        expect(prefs.getInt('badgeStyle'), BadgeVisualStyle.enamel.index);
        expect(prefs.getStringList('bookmarked_master_quotes'), ['mq_10', 'mq_20']);

        await dbA.close();
        await dbB.close();
      } finally {
        if (await tmpDir.exists()) await tmpDir.delete(recursive: true);
      }
    });

    test('V3TaskController full input logic: Notes, Daily uncheck ledger, To-Do exact coin reversal & completion row', () async {
      DateTime clock() => DateTime(2026, 12, 21, 9, 30);
      final ctrl = V3TaskController(useDb: false, clock: clock, initialState: const V3TaskState(coinBalance: 0));

      // 1. Notes field persists on save
      await ctrl.saveTask(type: TaskType.habit, title: 'Read 10 Pages', notes: 'Before sleep only', polarity: HabitPolarity.both);
      expect(ctrl.state.habits.first.notes, 'Before sleep only');

      // 2. Daily check + uncheck logs BOTH coin ledger entries
      await ctrl.saveTask(type: TaskType.daily, title: 'Exercise');
      final dailyId = ctrl.state.allDailies.first.id;
      await ctrl.toggleDailyToday(dailyId);
      expect(ctrl.state.coinBalance, 10);
      expect(ctrl.state.coinLedger.any((e) => e.reason == 'daily_complete'), isTrue);

      await ctrl.toggleDailyToday(dailyId);
      expect(ctrl.state.coinBalance, 0);
      expect(ctrl.state.coinLedger.any((e) => e.reason == 'daily_uncheck'), isTrue);

      // 3. To-Do check records v3_task_completions row & reverses EXACT awarded coins even if earn rule changes
      await ctrl.saveTask(type: TaskType.todo, title: 'Pay Bill');
      final todoId = ctrl.state.todos.first.id;
      await ctrl.toggleTodo(todoId);
      expect(ctrl.state.coinBalance, 10);
      expect(ctrl.state.completions.any((c) => c.taskId == todoId && c.kind == CompletionKind.complete), isTrue);

      // Change coin earn rule to 25 before unchecking -> must still reverse exact 10, not 25!
      await ctrl.updateCoinRules(earnPerTask: 25, penaltyPerMiss: 3);
      await ctrl.toggleTodo(todoId);
      expect(ctrl.state.coinBalance, 0);
      expect(ctrl.state.completions.any((c) => c.taskId == todoId), isFalse);
    });

    test('V3RecoveryController.deleteSavingsUnit clears legacy fallback so deleted unit does not resurrect', () async {
      final ctrl = V3RecoveryController(
        useDb: false,
        initialState: const V3RecoveryState(
          savingsUnits: [SavingsUnitConfig(id: 'u1', unitLabel: 'LKR', dailyRate: 500)],
        ),
      );
      await ctrl.deleteSavingsUnit('u1');
      expect(ctrl.state.savingsUnits, isEmpty);
      expect(ctrl.state.savingsUnitLabel, isEmpty);
      expect(ctrl.state.savingsDailyRate, 0.0);
    });
  });

  // =========================================================================
  // LAYER 3: WIDGET & VISUAL VERIFICATION TESTS
  // =========================================================================
  group('3. Widget & Visual Verification Tests', () {
    testWidgets('Visual Audit: render all 4 BadgeVisualStyles PNG to verify 3D Enamel vs Crisp Duotone contrast', (tester) async {
      tester.view.physicalSize = const Size(1000, 760);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: EndriamTheme.build(AppThemePreset.obsidian),
          home: Scaffold(
            backgroundColor: const Color(0xFF0A0B0E),
            body: RepaintBoundary(
              key: boundaryKey,
              child: Container(
                color: const Color(0xFF0A0B0E),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Endriam v3.5.0 — Badge Visual Styles (Unlocked vs Locked)',
                      style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 16),
                    for (final style in BadgeVisualStyle.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 120,
                              child: Text(
                                style.name,
                                style: const TextStyle(color: Color(0xFFD0D6E0), fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                            ),
                            MasteryBadgeWidget(
                              glyph: LucideGlyph.flame,
                              color: const Color(0xFFF59E0B),
                              tooltip: '7d',
                              size: 46,
                              unlocked: true,
                              style: style,
                            ),
                            const SizedBox(width: 14),
                            MasteryBadgeWidget(
                              glyph: LucideGlyph.shieldCheck,
                              color: const Color(0xFF10B981),
                              tooltip: '30d',
                              size: 46,
                              unlocked: true,
                              style: style,
                            ),
                            const SizedBox(width: 14),
                            MasteryBadgeWidget(
                              glyph: LucideGlyph.trophy,
                              color: const Color(0xFF8B5CF6),
                              tooltip: '90d',
                              size: 46,
                              unlocked: true,
                              style: style,
                            ),
                            const SizedBox(width: 14),
                            MasteryBadgeWidget(
                              glyph: LucideGlyph.flame,
                              color: const Color(0xFFF59E0B),
                              tooltip: 'locked',
                              size: 46,
                              unlocked: false,
                              style: style,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.runAsync(() async {
        final boundary = boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        final outFile = File(
          '/working_dir/c_069b49b11a559486/artifacts/file_generation/ttl=63d/intermediate/badges_visual_check.png',
        );
        await outFile.writeAsBytes(byteData!.buffer.asUint8List());
        expect(await outFile.exists(), isTrue);
        expect(await outFile.length(), greaterThan(5000));
      });
    });

    testWidgets('Today tab: tab-specific CTAs, locked creation drawer (no switcher), Notes field, zero Quit Timer', (tester) async {
      tester.view.physicalSize = const Size(900, 1850);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = V3TaskController(useDb: false, initialState: const V3TaskState());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [v3TaskControllerProvider.overrideWith((ref) => ctrl)],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: EndriamTheme.build(AppThemePreset.obsidian),
            home: const Scaffold(body: V3TodayScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Zero Quit Timer tab
      expect(find.byKey(const Key('today_tab_quitTimer')), findsNothing);
      expect(find.text('Quit'), findsNothing);

      // Habits tab CTA = Add Habit
      expect(find.text('Add Habit'), findsAtLeastNWidgets(1));
      await tester.tap(find.byKey(const Key('btn_add_v3_task')));
      await tester.pumpAndSettle();
      // Drawer is locked to Habit: Notes field present, no type switcher ChoiceChips for Daily/To-Do
      expect(find.byKey(const Key('field_task_notes')), findsOneWidget);
      expect(find.byKey(const Key('task_editor_locked_type')), findsOneWidget);
      Navigator.of(tester.element(find.byKey(const Key('field_task_notes')))).pop();
      await tester.pumpAndSettle();

      // Dailies tab CTA = Add Daily
      await tester.tap(find.byKey(const Key('today_tab_daily')));
      await tester.pumpAndSettle();
      expect(find.text('Add Daily'), findsAtLeastNWidgets(1));

      // To-Dos tab CTA = Add To-Do
      await tester.tap(find.byKey(const Key('today_tab_todo')));
      await tester.pumpAndSettle();
      expect(find.text('Add To-Do'), findsAtLeastNWidgets(1));
    });

    testWidgets('Progress tab: Heatmap style updates live across all 4 styles & zero Risk Radar', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(900, 1850);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          v3TaskControllerProvider.overrideWith((ref) => V3TaskController(useDb: false, initialState: const V3TaskState())),
          v3RecoveryControllerProvider.overrideWith((ref) => V3RecoveryController(useDb: false, initialState: const V3RecoveryState())),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: EndriamTheme.build(AppThemePreset.obsidian),
            home: const Scaffold(body: V3ProgressScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Risk Radar completely removed
      expect(find.text('Risk Radar'), findsNothing);
      // Heatmap card mounted
      expect(find.byKey(const Key('consistency_heatmap_card')), findsOneWidget);

      // Switch through heatmap styles and verify live badge text update
      final current = container.read(settingsProvider);
      await container.read(settingsProvider.notifier).update(current.copyWith(heatmapStyle: HeatmapStyle.thermalWarm));
      await tester.pumpAndSettle();
      expect(find.text('Thermal'), findsOneWidget);

      await container.read(settingsProvider.notifier).update(current.copyWith(heatmapStyle: HeatmapStyle.intensityBars));
      await tester.pumpAndSettle();
      expect(find.text('Bars'), findsOneWidget);

      await container.read(settingsProvider.notifier).update(current.copyWith(heatmapStyle: HeatmapStyle.dotMatrix));
      await tester.pumpAndSettle();
      expect(find.text('Dot Matrix'), findsOneWidget);
    });

    testWidgets('Settings screen: removed options absent & professional descriptions shown at 360dp', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(900, 1850);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            v3TaskControllerProvider.overrideWith((ref) => V3TaskController(useDb: false, initialState: const V3TaskState())),
            v3RecoveryControllerProvider.overrideWith((ref) => V3RecoveryController(useDb: false, initialState: const V3RecoveryState())),
            endriamProvider.overrideWith((ref) => EndriamNotifier(ref, useDb: false)),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: EndriamTheme.build(AppThemePreset.obsidian),
            home: const Scaffold(body: SettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Removed options must be gone
      expect(find.textContaining('Companion Tree'), findsNothing);
      expect(find.text('Pre-Risk Shield Alerts'), findsNothing);
      expect(find.textContaining('Slip Logging Rule'), findsNothing);
      // New option descriptions visible
      expect(find.textContaining('Track multiple currencies, hours, or custom units in Progress'), findsOneWidget);
    });
  });

  // =========================================================================
  // LAYER 4: SYSTEM / E2E & ACCEPTANCE TESTS
  // =========================================================================
  group('4. System / E2E & Acceptance Tests (Full AppShell User Journey)', () {
    testWidgets('Acceptance E2E: Top-bar Coins before Settings -> Today input -> Progress auto Calendar -> Rewards clean activity -> Toolkit', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(900, 1850);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();
      final todayKey = CalendarDateKey.fromDate(now);
      final taskCtrl = V3TaskController(useDb: false, clock: () => now, initialState: const V3TaskState(coinBalance: 0));
      final recCtrl = V3RecoveryController(
        useDb: false,
        clock: () => now,
        initialState: const V3RecoveryState(
          savingsUnits: [SavingsUnitConfig(id: 'u1', unitLabel: 'LKR', dailyRate: 300)],
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            v3TaskControllerProvider.overrideWith((ref) => taskCtrl),
            v3RecoveryControllerProvider.overrideWith((ref) => recCtrl),
            endriamProvider.overrideWith(
              (ref) => EndriamNotifier(
                ref,
                useDb: false,
                initialState: const EndriamState(
                  loading: false,
                  rescueTasks: [RescueTask(id: 'r1', title: 'Step outside for 2 mins', duration: '2m')],
                ),
              ),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: EndriamTheme.build(AppThemePreset.obsidian),
            home: const AppShell(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Today top-bar Coins pill is immediately to the LEFT of Settings icon
      final coinsRect = tester.getRect(find.byKey(const Key('top_coins_pill')));
      final settingsRect = tester.getRect(find.byKey(const Key('btn_top_settings')));
      expect(coinsRect.right, lessThanOrEqualTo(settingsRect.left));

      // 2. Add a Habit & tap Positive -> Coins pill updates to 10
      await taskCtrl.saveTask(type: TaskType.habit, title: 'Cold Shower', polarity: HabitPolarity.both);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('habit_plus_${taskCtrl.state.habits.first.id}')));
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byKey(const Key('top_coins_pill')), matching: find.text('10')), findsOneWidget);

      // 3. Switch to Progress -> Calendar auto-classified today as Clean, tap opens Breakdown sheet
      await tester.tap(find.text('Progress'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -260));
      await tester.pumpAndSettle();
      final todayTile = find.byKey(Key('cal_day_$todayKey'));
      await tester.tap(todayTile);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dot_calendar_day_breakdown_sheet')), findsOneWidget);
      expect(find.text('Cold Shower'), findsOneWidget);
      Navigator.of(tester.element(find.byKey(const Key('dot_calendar_day_breakdown_sheet')))).pop();
      await tester.pumpAndSettle();

      // 4. Switch to Rewards -> Recent Coin Activities show clean label (no underscore)
      await tester.tap(find.text('Rewards'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Positive Habit Logged'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Positive Habit Logged'), findsOneWidget);
      expect(find.text('habit_positive'), findsNothing);

      // 5. Switch to Toolkit -> Rescue Tasks shown directly, zero Recovery sub-tab
      await tester.tap(find.text('Toolkit'));
      await tester.pumpAndSettle();
      expect(find.text('Step outside for 2 mins'), findsOneWidget);
      expect(find.text('Recovery'), findsNothing);
    });
  });
}
