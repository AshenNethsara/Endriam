import 'dart:io';
import 'dart:ui' as ui;
import 'package:endriam/core/theme/endriam_theme.dart';
import 'package:endriam/core/widgets/companion_avatar.dart';
import 'package:endriam/data/models/models.dart';
import 'package:endriam/domain/entities/v3_entities.dart';
import 'package:endriam/features/shell/app_shell.dart';
import 'package:endriam/features/support/v3_support_screen.dart';
import 'package:endriam/l10n/generated/app_localizations.dart';
import 'package:endriam/state/app_providers.dart';
import 'package:endriam/state/v3_recovery_controller.dart';
import 'package:endriam/state/v3_task_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFonts() async {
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

  try {
    final phosphorData = rootBundle.load('packages/phosphoricons_flutter/lib/src/assets/fonts/Phosphor-Duotone.ttf');
    final phosphor = FontLoader('packages/phosphoricons_flutter/PhosphorDuotone')..addFont(phosphorData);
    await phosphor.load();
  } catch (_) {}
  try {
    final matFile = File('/home/spark/endriam_sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (await matFile.exists()) {
      final bytes = await matFile.readAsBytes();
      final mat = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(bytes.buffer)));
      await mat.load();
    }
  } catch (_) {}
}

Future<void> _captureBoundary(
  WidgetTester tester,
  GlobalKey key,
  String outPath,
) async {
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 2.0));
  final byteData = await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.png));
  final bytes = byteData!.buffer.asUint8List();
  await tester.runAsync(() async {
    final file = File(outPath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Black-Box End-to-End Functional & Narrow-Screen Visual Audit', () {
    testWidgets('All 15 CompanionAvatar assets (3 styles x 5 stages) load and render cleanly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: EndriamTheme.build(AppThemePreset.obsidian),
          home: Scaffold(
            body: Column(
              children: [
                for (final style in CompanionTreeStyle.values)
                  Row(
                    children: [
                      for (final stage in AvatarStage.values)
                        CompanionAvatar(
                          stage: stage,
                          style: style,
                          size: 64,
                          accentColor: const Color(0xFF72B896),
                          surfaceColor: const Color(0xFF151A22),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('companion_avatar_image')), findsNWidgets(15));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Black-box Support Evening Review: two independent labeled groups + save & persist (360dp)',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360 * 2, 780 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final recCtrl = V3RecoveryController(
        useDb: false,
        clock: () => DateTime(2026, 12, 20, 21, 0),
        initialState: const V3RecoveryState(recoveryEnabled: true),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            v3RecoveryControllerProvider.overrideWith((ref) => recCtrl),
          ],
          child: MaterialApp(
            theme: EndriamTheme.build(AppThemePreset.obsidian),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: V3SupportScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify both question labels are visible so users understand what the 2 button pairs mean
      expect(find.text('1. How did today go?'), findsOneWidget);
      expect(find.text('2. How hard was today?'), findsOneWidget);

      // Select Minor Lapse + Hard independently
      await tester.ensureVisible(find.byKey(const Key('review_lapse_chip')));
      await tester.tap(find.byKey(const Key('review_lapse_chip')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('review_hard_chip')));
      await tester.tap(find.byKey(const Key('review_hard_chip')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('field_evening_note')), 'Late-night urge resisted');
      await tester.ensureVisible(find.byKey(const Key('btn_save_evening_review')));
      await tester.tap(find.byKey(const Key('btn_save_evening_review')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('evening_review_logged_text')), findsOneWidget);
      expect(recCtrl.state.reviewForDate('2026-12-20')?.outcome, ReviewOutcome.lapse);
      expect(recCtrl.state.reviewForDate('2026-12-20')?.difficulty, ReviewDifficulty.hard);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Black-box Full-Screen Settings opens with full 360dp width (zero left gap) and zero overflow',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360 * 2, 780 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final taskCtrl = V3TaskController(useDb: false, clock: () => DateTime(2026, 12, 20, 10, 0));
      final recCtrl = V3RecoveryController(useDb: false, clock: () => DateTime(2026, 12, 20, 10, 0));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            v3TaskControllerProvider.overrideWith((ref) => taskCtrl),
            v3RecoveryControllerProvider.overrideWith((ref) => recCtrl),
          ],
          child: MaterialApp(
            theme: EndriamTheme.build(AppThemePreset.obsidian),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const AppShell(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_top_settings')));
      await tester.pumpAndSettle();

      final settingsFinder = find.byKey(const Key('settings_drawer'));
      expect(settingsFinder, findsOneWidget);
      final rect = tester.getRect(settingsFinder);
      expect(rect.left, 0.0);
      expect(rect.width, 360.0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Full 5-screen visual audit render (v3.3.0 screenshots) with zero RenderFlex overflows',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(_loadFonts);

      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fixedNow = DateTime(2026, 12, 20, 10, 0);
      final taskCtrl = V3TaskController(
        useDb: false,
        clock: () => fixedNow,
        initialState: const V3TaskState(coinBalance: 165, lifetimePositivePoints: 320),
      );
      final recCtrl = V3RecoveryController(
        useDb: false,
        clock: () => fixedNow,
        initialState: const V3RecoveryState(recoveryEnabled: true),
      );

      await taskCtrl.saveTask(
        title: 'Deep Focus Block (25m)',
        type: TaskType.habit,
        polarity: HabitPolarity.both,
        tags: const ['study', 'focus'],
      );
      await taskCtrl.saveTask(
        title: 'Drink Water',
        type: TaskType.habit,
        polarity: HabitPolarity.positive,
        tags: const ['health'],
      );
      await taskCtrl.saveTask(
        title: 'Morning Walk',
        type: TaskType.daily,
        schedule: const DailySchedule.everyDay(),
        reminderTime: '07:00',
      );
      final dailyId = taskCtrl.state.dailiesDueOn('2026-12-20').first.id;
      await taskCtrl.toggleDailyToday(dailyId);
      await taskCtrl.saveTask(
        title: 'Read 10 Pages',
        type: TaskType.daily,
        schedule: const DailySchedule.everyDay(),
        reminderTime: '21:00',
      );
      await taskCtrl.saveTask(
        title: 'Weekly Study Plan',
        type: TaskType.todo,
        checklist: const [
          ChecklistItem(id: 'c1', title: 'Review lecture notes', done: true),
          ChecklistItem(id: 'c2', title: 'Complete practice set', done: false),
        ],
      );
      await taskCtrl.addShopItem(title: 'Specialty Coffee', coinCost: 40);
      await taskCtrl.addShopItem(title: '1 Hour Movie Night', coinCost: 80);
      await recCtrl.addOrUpdateReason(text: 'Stay sharp and calm for my studies');
      await recCtrl.addOrUpdateReason(text: 'Protect my sleep and focus every night');

      for (int i = 1; i <= 15; i++) {
        final d = fixedNow.subtract(Duration(days: i));
        final key = CalendarDateKey.fromDate(d);
        await recCtrl.saveEveningReview(
          dateKey: key,
          outcome: i == 5 ? ReviewOutcome.lapse : ReviewOutcome.clean,
          difficulty: i == 5 ? ReviewDifficulty.hard : ReviewDifficulty.easy,
        );
      }

      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: ProviderScope(
            overrides: [
              v3TaskControllerProvider.overrideWith((ref) => taskCtrl),
              v3RecoveryControllerProvider.overrideWith((ref) => recCtrl),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: EndriamTheme.build(AppThemePreset.obsidian),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const AppShell(),
            ),
          ),
        ),
      );

      // 1. Today
      await _captureBoundary(tester, boundaryKey, 'docs/screenshots/01_today.png');
      expect(tester.takeException(), isNull);

      // 2. Progress
      await tester.tap(find.text('Progress'));
      await _captureBoundary(tester, boundaryKey, 'docs/screenshots/02_progress.png');
      expect(tester.takeException(), isNull);

      // 3. Rewards (3D Strong Tree + symmetrical 2-col Phosphor Duotone Milestones)
      await tester.tap(find.text('Rewards'));
      await _captureBoundary(tester, boundaryKey, 'docs/screenshots/03_rewards.png');
      expect(tester.takeException(), isNull);

      // 4. Support (scrolled so crystal-clear Evening Review is front and center)
      await tester.tap(find.text('Support'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -320));
      await _captureBoundary(tester, boundaryKey, 'docs/screenshots/04_support.png');
      expect(tester.takeException(), isNull);

      // 5. Settings (full screen)
      await tester.tap(find.byKey(const Key('btn_top_settings')));
      await _captureBoundary(tester, boundaryKey, 'docs/screenshots/05_settings.png');
      expect(tester.takeException(), isNull);
    });
  });
}
