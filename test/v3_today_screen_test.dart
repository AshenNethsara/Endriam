import 'package:endriam/core/theme/endriam_theme.dart';
import 'package:endriam/domain/entities/v3_entities.dart';
import 'package:endriam/features/shell/app_shell.dart';
import 'package:endriam/features/today/v3_today_screen.dart';
import 'package:endriam/l10n/generated/app_localizations.dart';
import 'package:endriam/state/app_providers.dart';
import 'package:endriam/state/v3_recovery_controller.dart';
import 'package:endriam/state/v3_task_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrapWithApp(Widget child, {required List<Override> overrides}) {
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: EndriamTheme.build(AppThemePreset.obsidian),
        home: child,
      ),
    );
  }

  testWidgets('Phase 2 full offline day: Habits (+/-), Dailies streak, Checklist To-Dos, Quit Timer, Tags', (tester) async {
    DateTime fixedClock() => DateTime(2026, 12, 20, 10, 0);
    final controller = V3TaskController(
      useDb: false,
      clock: fixedClock,
      initialState: const V3TaskState(coinBalance: 0),
    );

    await controller.saveTask(
      type: TaskType.habit,
      title: 'Drink Water',
      polarity: HabitPolarity.both,
      tags: const ['health'],
    );
    await controller.saveTask(
      type: TaskType.daily,
      title: 'Morning Walk',
      tags: const ['health'],
      schedule: const DailySchedule.everyDay(),
      reminderTime: '07:30',
    );
    await controller.saveTask(
      type: TaskType.todo,
      title: 'Prepare Study Notes',
      tags: const ['study'],
      checklist: const [
        ChecklistItem(id: 'c1', title: 'Read chapter 1'),
        ChecklistItem(id: 'c2', title: 'Write summary'),
      ],
    );
    await controller.saveTask(
      type: TaskType.quitTimer,
      title: 'No Late Scrolling',
      tags: const ['focus'],
      quitStartMs: DateTime(2026, 12, 15, 10, 0).millisecondsSinceEpoch,
      dailySavingsRate: 1.5,
      savingsUnitLabel: 'hours',
    );

    await tester.pumpWidget(
      wrapWithApp(
        const V3TodayScreen(),
        overrides: [
          v3TaskControllerProvider.overrideWith((ref) => controller),
          v3RecoveryControllerProvider.overrideWith((ref) => V3RecoveryController(useDb: false, initialState: const V3RecoveryState(recoveryEnabled: true))),
        ],
      ),
    );
    await tester.pumpAndSettle();

    // All 4 sections render cleanly
    expect(find.text('Drink Water'), findsOneWidget);
    expect(find.text('Morning Walk'), findsOneWidget);
    expect(find.text('Prepare Study Notes'), findsOneWidget);
    expect(find.text('No Late Scrolling'), findsOneWidget);

    // Tap positive habit -> +10 coins
    final habitId = controller.state.habits.first.id;
    await tester.tap(find.byKey(Key('habit_plus_$habitId')));
    await tester.pumpAndSettle();
    expect(controller.state.coinBalance, 10);

    // Tap negative habit -> -3 coins (balance = 7)
    await tester.tap(find.byKey(Key('habit_minus_$habitId')));
    await tester.pumpAndSettle();
    expect(controller.state.coinBalance, 7);

    // Complete Daily -> +10 coins (balance = 17) & streak = 1 day
    final dailyId = controller.state.allDailies.first.id;
    await tester.tap(find.byKey(Key('daily_check_$dailyId')));
    await tester.pumpAndSettle();
    expect(controller.state.coinBalance, 17);
    expect(find.textContaining('1 day'), findsOneWidget);

    // Toggle checklist item on To-Do
    final todoId = controller.state.todos.first.id;
    await tester.tap(find.byKey(Key('todo_sub_${todoId}_c1')));
    await tester.pumpAndSettle();
    expect(controller.state.todos.first.checklist.first.done, isTrue);

    // Filter by #study tag -> hides health habit, keeps study To-Do
    await tester.tap(find.text('#study'));
    await tester.pumpAndSettle();
    expect(find.text('Prepare Study Notes'), findsOneWidget);
    expect(find.text('Drink Water'), findsNothing);
  });

  testWidgets('AppShell renders v3.0 4 tabs (Today, Progress, Rewards, Support) and Settings Drawer', (tester) async {
    await tester.pumpWidget(
      wrapWithApp(
        const AppShell(),
        overrides: [
          v3TaskControllerProvider.overrideWith(
            (ref) => V3TaskController(useDb: false, initialState: const V3TaskState()),
          ),
          endriamProvider.overrideWith((ref) => EndriamNotifier(ref, useDb: false)),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);
    expect(find.text('Rewards'), findsOneWidget);
    expect(find.text('Support'), findsOneWidget);

    // Open Settings Drawer
    await tester.tap(find.byKey(const Key('btn_top_settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings_drawer')), findsOneWidget);
  });
}
