import 'dart:convert';
import 'package:endriam/core/services/google_drive_sync_service.dart';
import 'package:endriam/core/theme/endriam_theme.dart';
import 'package:endriam/data/models/models.dart';
import 'package:endriam/features/patterns/patterns_screen.dart';
import 'package:endriam/features/plan/plan_screen.dart';
import 'package:endriam/features/settings/settings_screen.dart';
import 'package:endriam/features/shell/app_shell.dart';
import 'package:endriam/features/today/today_screen.dart';
import 'package:endriam/features/splash/minimal_splash_screen.dart';
import 'package:endriam/features/focus/focus_screen.dart';
import 'package:endriam/l10n/generated/app_localizations.dart';
import 'package:endriam/state/app_providers.dart';
import 'package:endriam/state/v3_task_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

EndriamState _richSeedState() {
  return EndriamState(
    loading: false,
    habits: const [
      HabitItem(
        id: 'h1',
        title: 'Morning Deep Work',
        scheduledTime: '07:00',
        completedToday: false,
        overdueDays: 2,
        baseXp: 25,
        expanded: false,
        subtasks: [
          SubStepItem(text: 'Phone on airplane mode', done: false),
          SubStepItem(text: '25 min Pomodoro block', done: false),
        ],
      ),
      HabitItem(
        id: 'h2',
        title: 'Read 10 Pages',
        scheduledTime: '21:00',
        completedToday: true,
        baseXp: 10,
      ),
    ],
    goals: const [
      MilestoneGoal(
        id: 'g1',
        title: 'Complete Flutter v2.2',
        currentStep: 2,
        targetStep: 5,
        unit: 'milestones',
        milestones: [
          SubStepItem(text: 'Lucide SVG Icons', done: true),
          SubStepItem(text: 'Sparks Tradition Fix', done: false),
        ],
      ),
    ],
    todos: const [
      QuickTodo(id: 't1', title: 'Test armeabi-v7a APK', done: false),
    ],
    ifThenRules: const [
      IfThenRule(
        id: 'r1',
        ifTrigger: 'I feel urge to scroll at night',
        thenAction: 'Put phone on desk and read 2 pages',
      ),
    ],
    shopItems: const [
      RewardShopItem(id: 's1', title: 'Specialty Coffee', coinCost: 20),
    ],
    riskByHour: List<int>.generate(24, (h) => h == 22 ? 6 : (h == 14 ? 3 : 0)),
    progress: const UserProgress(
      xp: 40,
      level: 3,
      coins: 55,
      hp: 45,
      streakDays: 5,
      unlockedBadges: {'first_step'},
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('1. Bundled Offline Assets & Data Integrity', () {
    test('quotes_208.json loads 208 bilingual quotes with valid EN & SI', () async {
      final raw = await rootBundle.loadString('assets/data/quotes_208.json');
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => QuoteItem.fromJson(e as Map<String, dynamic>))
          .toList();
      expect(list.length, 208);
      for (final q in list) {
        expect(q.en.trim().isNotEmpty, isTrue);
        expect(q.si.trim().isNotEmpty, isTrue);
        expect(q.tradition.trim().isNotEmpty, isTrue);
      }
    });

    test('sparks_204.json loads 204 sparks: 102 social_courage + 102 out_of_box', () async {
      final raw = await rootBundle.loadString('assets/data/sparks_204.json');
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => SparkItem.fromJson(e as Map<String, dynamic>))
          .toList();
      expect(list.length, 204);
      final courage = list.where((s) => s.category == 'Social Courage').length;
      final outOfBox = list.where((s) => s.category == 'Out of the Box').length;
      expect(courage, 102);
      expect(outOfBox, 102);
      for (final s in list) {
        expect(s.en.trim().isNotEmpty, isTrue);
        expect(s.si.trim().isNotEmpty, isTrue);
      }
    });

    test('guide_chapters.json loads 4 bilingual practice guide chapters', () async {
      final raw = await rootBundle.loadString('assets/data/guide_chapters.json');
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => GuideChapter.fromJson(e as Map<String, dynamic>))
          .toList();
      expect(list.length, 4);
      for (final ch in list) {
        expect(ch.titleEn.trim().isNotEmpty, isTrue);
        expect(ch.summaryEn.trim().isNotEmpty, isTrue);
        expect(ch.summarySi.trim().isNotEmpty, isTrue);
      }
    });
  });

  group('2. State & Business Logic Input Processing', () {
    test('Habit sub-steps auto-complete parent habit & Red-Task awards +50% XP + red_slayer badge', () async {
      final container = ProviderContainer(
        overrides: [
          endriamProvider.overrideWith(
            (ref) => EndriamNotifier(ref, initialState: _richSeedState(), useDb: false),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(endriamProvider.notifier);
      notifier.toggleHabitExpanded('h1');
      expect(container.read(endriamProvider).habits.first.expanded, isTrue);

      await notifier.toggleHabitSubStep('h1', 0);
      expect(container.read(endriamProvider).habits.first.completedToday, isFalse);

      final msg = await notifier.toggleHabitSubStep('h1', 1);
      final after = container.read(endriamProvider);
      expect(after.habits.first.completedToday, isTrue);
      expect(after.progress.unlockedBadges.contains('red_slayer'), isTrue);
      expect(after.progress.coins, greaterThan(55));
      expect(msg, isNotNull);
    });

    test('Goal milestone add, toggle, delete & +1 increment', () async {
      final container = ProviderContainer(
        overrides: [
          endriamProvider.overrideWith(
            (ref) => EndriamNotifier(ref, initialState: _richSeedState(), useDb: false),
          ),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(endriamProvider.notifier);

      await notifier.addGoalMilestone('g1', 'Verify Golden PNGs');
      expect(container.read(endriamProvider).goals.first.milestones.length, 3);

      await notifier.toggleGoalMilestone('g1', 1);
      expect(container.read(endriamProvider).goals.first.milestones[1].done, isTrue);

      await notifier.deleteGoalMilestone('g1', 0);
      expect(container.read(endriamProvider).goals.first.milestones.length, 2);

      await notifier.incrementGoal('g1');
      expect(container.read(endriamProvider).goals.first.currentStep, 2);
    });

    test('Quick To-Do CRUD & Reward Shop add/redeem', () async {
      final container = ProviderContainer(
        overrides: [
          endriamProvider.overrideWith(
            (ref) => EndriamNotifier(ref, initialState: _richSeedState(), useDb: false),
          ),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(endriamProvider.notifier);

      await notifier.saveTodo(title: 'Push docs to GitHub');
      expect(container.read(endriamProvider).todos.length, 2);
      final newId = container.read(endriamProvider).todos.first.id;
      await notifier.toggleTodo(newId);
      expect(container.read(endriamProvider).todos.first.done, isTrue);
      await notifier.deleteTodo(newId);
      expect(container.read(endriamProvider).todos.length, 1);

      await notifier.addShopItem('Movie Night', 30);
      expect(container.read(endriamProvider).shopItems.length, 2);
      final addedItem = container.read(endriamProvider).shopItems.last;
      final coinsBefore = container.read(endriamProvider).progress.coins;
      final ok = await notifier.redeemShopItem(addedItem);
      expect(ok, isTrue);
      expect(container.read(endriamProvider).progress.coins, coinsBefore - 30);
    });

    test('24h Risk Radar adjustHourRisk clamps 0..10 & logSlip adds +2 risk', () async {
      final container = ProviderContainer(
        overrides: [
          endriamProvider.overrideWith(
            (ref) => EndriamNotifier(ref, initialState: _richSeedState(), useDb: false),
          ),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(endriamProvider.notifier);

      await notifier.adjustHourRisk(22, 1);
      expect(container.read(endriamProvider).riskByHour[22], 7);
      await notifier.adjustHourRisk(0, -5);
      expect(container.read(endriamProvider).riskByHour[0], 0);

      await notifier.logSlip(hourOfDay: 22, triggerNote: 'Late night YouTube');
      expect(container.read(endriamProvider).riskByHour[22], 9);
      expect(container.read(endriamProvider).slips.length, 1);
    });

    test('RescueTask CRUD adds, completes (+1), updates, and deletes cleanly (category-free)', () async {
      final container = ProviderContainer(
        overrides: [
          endriamProvider.overrideWith(
            (ref) => EndriamNotifier(ref, initialState: _richSeedState(), useDb: false),
          ),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(endriamProvider.notifier);

      await notifier.addRescueTask('Do 15 pushups', duration: '2m');
      expect(container.read(endriamProvider).rescueTasks.length, 1);
      final created = container.read(endriamProvider).rescueTasks.first;
      expect(created.title, 'Do 15 pushups');
      expect(created.duration, '2m');
      expect(created.doneCount, 0);

      await notifier.completeRescueTask(created.id);
      expect(container.read(endriamProvider).rescueTasks.first.doneCount, 1);

      await notifier.updateRescueTask(created.copyWith(title: 'Do 20 pushups', duration: '5m'));
      expect(container.read(endriamProvider).rescueTasks.first.title, 'Do 20 pushups');

      await notifier.deleteRescueTask(created.id);
      expect(container.read(endriamProvider).rescueTasks, isEmpty);
    });

    test('Master quotes asset contains all 1,591 quotes across 8 Knowledge Systems x 4 Life Focuses', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final raw = await rootBundle.loadString('assets/data/quotes_master.json');
      final list = (jsonDecode(raw) as List)
          .map((e) => MasterQuote.fromJson(e as Map<String, dynamic>))
          .toList();
      expect(list.length, 1591);
      final cats = list.map((q) => q.category).toSet();
      final subs = list.map((q) => q.subtopic).toSet();
      expect(cats.length, 8);
      expect(subs.length, 4);
    });

    test('GoogleDriveSyncService builds valid appDataFolder multipart/related payload', () {
      final bytes = GoogleDriveSyncService.buildMultipartBody(
        boundary: 'test_b',
        jsonContent: '{"version":2}',
      );
      final body = utf8.decode(bytes);
      expect(body.contains('--test_b\r\n'), isTrue);
      expect(body.contains('"parents":["appDataFolder"]'), isTrue);
      expect(body.contains('"name":"endriam_backup.json"'), isTrue);
      expect(body.contains('{"version":2}'), isTrue);
      expect(body.endsWith('--test_b--\r\n'), isTrue);
    });

    test('Daily Rollover resets habits & increments overdueDays when not in Rest Mode', () async {
      SharedPreferences.setMockInitialValues({'endriam_last_open_date': '2026-12-16'});
      final container = ProviderContainer(
        overrides: [
          endriamProvider.overrideWith(
            (ref) => EndriamNotifier(ref, initialState: _richSeedState(), useDb: false),
          ),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(endriamProvider.notifier);

      final rolled = await notifier.runDailyRolloverIfNeeded(overrideTodayKey: '2026-12-17');
      expect(rolled, isTrue);
      final h1 = container.read(endriamProvider).habits.firstWhere((h) => h.id == 'h1');
      final h2 = container.read(endriamProvider).habits.firstWhere((h) => h.id == 'h2');
      expect(h1.overdueDays, 3);
      expect(h2.completedToday, isFalse);
      expect(h2.overdueDays, 0);
    });
  });

  group('3. Widget UI & Interactive Parity Checks', () {
    testWidgets('FocusScreen Bento Tabs adds Rescue Task & browses 8 Knowledge Systems Quotes', (tester) async {
      final rawQuotes = await tester.runAsync(() => rootBundle.loadString('assets/data/quotes_master.json')) ?? '[]';
      final parsedQuotes = (jsonDecode(rawQuotes) as List<dynamic>)
          .map((e) => MasterQuote.fromJson(e as Map<String, dynamic>))
          .toList();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            endriamProvider.overrideWith(
              (ref) => EndriamNotifier(ref, initialState: _richSeedState(), useDb: false),
            ),
            masterQuotesProvider.overrideWith((ref) async => parsedQuotes),
          ],
          child: MaterialApp(
            theme: EndriamTheme.build(AppThemePreset.obsidian),
            home: const Scaffold(body: FocusScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('input_rescue_task')), 'Drink water & walk 5 min');
      await tester.tap(find.byKey(const Key('btn_add_rescue_task')));
      await tester.pumpAndSettle();
      expect(find.text('Drink water & walk 5 min'), findsOneWidget);

      await tester.tap(find.byKey(const Key('focus_tab_quotes')));
      await tester.pumpAndSettle();
      expect(find.text('Buddhism'), findsOneWidget);
      expect(find.text('Stoicism'), findsOneWidget);

      await tester.tap(find.byKey(const Key('bento_sys_0')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chip_focus_Discipline & Habits')), findsOneWidget);
    });

    testWidgets('TodayScreen 0-habit Clean-Slate shows Focus Rescue shortcut', (tester) async {
      final emptyState = _richSeedState().copyWith(habits: const []);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            endriamProvider.overrideWith(
              (ref) => EndriamNotifier(ref, initialState: emptyState, useDb: false),
            ),
          ],
          child: MaterialApp(
            theme: EndriamTheme.build(AppThemePreset.obsidian),
            home: const Scaffold(body: TodayScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Focus Rescue & Wisdom'), findsOneWidget);
    });

    testWidgets('PlanScreen renames Habits -> Dailies in Habitica 3-Type mode', (tester) async {
      final container = ProviderContainer(
        overrides: [
          endriamProvider.overrideWith(
            (ref) => EndriamNotifier(ref, initialState: _richSeedState(), useDb: false),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(settingsProvider.notifier).update(
            const AppSettings(planStructure: PlanStructureMode.habitica),
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: EndriamTheme.build(AppThemePreset.obsidian),
            home: const Scaffold(body: PlanScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Dailies'), findsWidgets);
    });

    testWidgets('PatternsScreen renders Risk Radar & all 4 Heatmap styles without overflow', (tester) async {
      final container = ProviderContainer(
        overrides: [
          endriamProvider.overrideWith(
            (ref) => EndriamNotifier(ref, initialState: _richSeedState(), useDb: false),
          ),
        ],
      );
      addTearDown(container.dispose);

      for (final style in HeatmapStyle.values) {
        await container.read(settingsProvider.notifier).update(
              AppSettings(heatmapStyle: style),
            );
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: EndriamTheme.build(AppThemePreset.obsidian),
              home: const Scaffold(body: PatternsScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Log Slip'), findsOneWidget);
      }
    });

    testWidgets('SettingsScreen shows Practice Guide & EN/SI Font Size Sliders', (tester) async {
      final rawGuide = await tester.runAsync(() => rootBundle.loadString('assets/data/guide_chapters.json')) ?? '[]';
      final chapters = (jsonDecode(rawGuide) as List<dynamic>)
          .map((e) => GuideChapter.fromJson(e as Map<String, dynamic>))
          .toList();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            endriamProvider.overrideWith(
              (ref) => EndriamNotifier(ref, initialState: _richSeedState(), useDb: false),
            ),
            guideChaptersProvider.overrideWith((ref) async => chapters),
          ],
          child: MaterialApp(
            theme: EndriamTheme.build(AppThemePreset.obsidian),
            home: const Scaffold(body: SettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Bilingual Practice Guide'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Bilingual Practice Guide'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('English Font Size'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('English Font Size'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Sinhala Font Size'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Sinhala Font Size'), findsOneWidget);
    });

    testWidgets('AppShell renders all 4 bottom nav tabs cleanly', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            endriamProvider.overrideWith(
              (ref) => EndriamNotifier(ref, initialState: _richSeedState(), useDb: false),
            ),
            v3TaskControllerProvider.overrideWith(
              (ref) => V3TaskController(useDb: false, initialState: const V3TaskState()),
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
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Progress'), findsOneWidget);
      expect(find.text('Rewards'), findsOneWidget);
      expect(find.text('Support'), findsOneWidget);
    });

    testWidgets('MinimalSplashGate renders OLED Minimal Splash & fades to child', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: EndriamTheme.build(AppThemePreset.values.first),
          home: const MinimalSplashGate(
            duration: Duration(milliseconds: 200),
            child: Scaffold(body: Center(child: Text('HOME_READY'))),
          ),
        ),
      );
      expect(find.byKey(const Key('minimal_splash_screen')), findsOneWidget);
      expect(find.text('Endriam'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(milliseconds: 600));
      expect(find.text('HOME_READY'), findsOneWidget);
    });

    testWidgets('TodayScreen Zero-Scroll: 4-Week Heatmap present, No Quest/Quotes, Pace only when habits exist', (tester) async {
      final container = ProviderContainer(
        overrides: [
          endriamProvider.overrideWith((ref) => EndriamNotifier(ref, useDb: false)),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: EndriamTheme.build(AppThemePreset.values.first),
            home: const Scaffold(body: TodayScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 0 habits: Heatmap visible, Streak visible, Pace hidden, Quest & Quote removed
      expect(find.byKey(const Key('consistency_heatmap_card')), findsOneWidget);
      expect(find.byKey(const Key('kpi_streak_tile')), findsOneWidget);
      expect(find.byKey(const Key('kpi_pace_tile')), findsNothing);
      expect(find.text('Weekly Quest'), findsNothing);
      expect(find.byKey(const Key('today_quote_card')), findsNothing);

      // Add a habit -> Pace appears alongside Streak
      await container.read(endriamProvider.notifier).saveHabit(
            title: 'Morning Study',
            scheduledTime: '07:00',
          );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('kpi_pace_tile')), findsOneWidget);
    });
  });
}
