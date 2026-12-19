import 'dart:convert';
import 'dart:io';
import 'package:endriam/core/theme/endriam_theme.dart';
import 'package:endriam/data/models/models.dart';
import 'package:endriam/features/patterns/patterns_screen.dart';
import 'package:endriam/features/plan/plan_screen.dart';
import 'package:endriam/features/settings/settings_screen.dart';
import 'package:endriam/features/shell/app_shell.dart';
import 'package:endriam/features/focus/focus_screen.dart';
import 'package:endriam/state/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadRealFonts() async {
  final jakarta = FontLoader('PlusJakartaSans')
    ..addFont(rootBundle.load('assets/fonts/PlusJakartaSans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/PlusJakartaSans-Bold.ttf'));
  await jakarta.load();

  final abhaya = FontLoader('AbhayaLibre')
    ..addFont(rootBundle.load('assets/fonts/AbhayaLibre-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/AbhayaLibre-Medium.ttf'))
    ..addFont(rootBundle.load('assets/fonts/AbhayaLibre-SemiBold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/AbhayaLibre-Bold.ttf'));
  await abhaya.load();
}

EndriamState _demoState() {
  final now = DateTime.now();
  final logs = <String, double>{};
  for (int i = 0; i < 28; i++) {
    final d = now.subtract(Duration(days: i));
    final k = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    logs[k] = i % 5 == 0 ? 1.0 : (i % 3 == 0 ? 0.65 : (i % 2 == 0 ? 0.35 : 0.0));
  }
  return EndriamState(
    loading: false,
    habits: const [
      HabitItem(
        id: 'h1',
        title: 'Deep Study Session',
        scheduledTime: '06:30',
        baseXp: 25,
        completedToday: false,
        overdueDays: 2,
        expanded: true,
        subtasks: [
          SubStepItem(text: 'Phone on Airplane Mode', done: true),
          SubStepItem(text: '45 min focused study block', done: false),
        ],
      ),
      HabitItem(
        id: 'h2',
        title: 'Mindful Breathing (5m)',
        scheduledTime: '08:00',
        baseXp: 15,
        completedToday: true,
      ),
    ],
    goals: const [
      MilestoneGoal(
        id: 'g1',
        title: 'Ship Endriam v2.2',
        currentStep: 2,
        targetStep: 3,
        unit: 'steps',
        milestones: [
          SubStepItem(text: 'Exact Lucide SVG Icons', done: true),
          SubStepItem(text: '204 Mindset Sparks Fixed', done: true),
          SubStepItem(text: 'Verified armeabi-v7a APK', done: false),
        ],
      ),
    ],
    todos: const [
      QuickTodo(id: 't1', title: 'Review Sinhala Abhaya Libre sizing', done: false),
    ],
    ifThenRules: const [
      IfThenRule(
        id: 'r1',
        ifTrigger: 'I reach for my phone after 10 PM',
        thenAction: 'Put it across the room & read 2 pages',
      ),
    ],
    shopItems: const [
      RewardShopItem(id: 's1', title: 'Specialty Coffee', coinCost: 25),
      RewardShopItem(id: 's2', title: '1h Guilt-Free Gaming', coinCost: 50),
    ],
    dailyLogs: logs,
    riskByHour: List<int>.generate(24, (h) {
      if (h == 22) return 8;
      if (h == 23) return 6;
      if (h == 14) return 4;
      if (h == 15) return 3;
      return 0;
    }),
    progress: const UserProgress(
      level: 5,
      xp: 85,
      coins: 120,
      streakDays: 12,
      hp: 90,
      unlockedBadges: {'first_step', 'week_warrior', 'red_slayer'},
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Render 6 verified v2.2.0 visual audit screenshots', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(_loadRealFonts);

    final rawQuotes = await tester.runAsync(() => rootBundle.loadString('assets/data/quotes_208.json')) ?? '[]';
    final quotes = (jsonDecode(rawQuotes) as List<dynamic>)
        .map((e) => QuoteItem.fromJson(e as Map<String, dynamic>))
        .toList();

    final rawSparks = await tester.runAsync(() => rootBundle.loadString('assets/data/sparks_204.json')) ?? '[]';
    final sparks = (jsonDecode(rawSparks) as List<dynamic>)
        .map((e) => SparkItem.fromJson(e as Map<String, dynamic>))
        .toList();

    final rawGuide = await tester.runAsync(() => rootBundle.loadString('assets/data/guide_chapters.json')) ?? '[]';
    final chapters = (jsonDecode(rawGuide) as List<dynamic>)
        .map((e) => GuideChapter.fromJson(e as Map<String, dynamic>))
        .toList();

    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Widget buildHost(Widget child, {AppSettings settings = const AppSettings()}) {
      return ProviderScope(
        overrides: [
          settingsProvider.overrideWith((ref) => SettingsNotifier()..state = settings),
          endriamProvider.overrideWith((ref) => EndriamNotifier(ref, initialState: _demoState(), useDb: false)),
          quotesProvider.overrideWith((ref) => QuotesNotifier(ref, initialQuotes: quotes)),
          sparksProvider.overrideWith((ref) => SparksNotifier(initialSparks: sparks)),
          guideChaptersProvider.overrideWith((ref) async => chapters),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: EndriamTheme.build(
            settings.themePreset,
            englishFontScale: settings.englishFontScale,
          ),
          home: child,
        ),
      );
    }

    Directory('/tmp/endriam_v220/test/goldens').createSync(recursive: true);

    // 1. Today Screen (inside AppShell so top bar + Lucide bottom nav are shown!)
    await tester.pumpWidget(buildHost(const AppShell()));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/01_today.png'));

    // 2. Plan Screen
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/02_plan.png'));

    // 3. Focus Screen (Bento Tabs: Do Instead + 1,591 Quotes)
    await tester.pumpWidget(
      buildHost(
        const Scaffold(body: SafeArea(child: FocusScreen())),
        settings: const AppSettings(sinhalaQuotes: true, sinhalaFontScale: 1.2),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/03_focus.png'));

    // 4. Patterns Screen
    await tester.pumpWidget(buildHost(const Scaffold(body: SafeArea(child: PatternsScreen()))));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/04_patterns.png'));

    // 5. Settings Top (Practice Guide + EN/SI Font Size Sliders)
    await tester.pumpWidget(buildHost(const Scaffold(body: SafeArea(child: SettingsScreen()))));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/05_settings_guide_fonts.png'));

    // 6. Settings Scrolled (Badge Visual Style + Live Preview + Rules)
    await tester.drag(find.byType(ListView).first, const Offset(0, -680));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/06_settings_badges_rules.png'));
  });
}
