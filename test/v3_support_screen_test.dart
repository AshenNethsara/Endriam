import 'package:endriam/core/theme/endriam_theme.dart';
import 'package:endriam/data/models/models.dart';
import 'package:endriam/features/support/v3_support_screen.dart';
import 'package:endriam/l10n/generated/app_localizations.dart';
import 'package:endriam/state/app_providers.dart';
import 'package:endriam/state/v3_recovery_controller.dart';
import 'package:endriam/state/v3_task_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Phase 4 Recovery: SOS offline flow, midnight-safe Morning Pledge, and cleaned Support tab', (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    DateTime fixedClock() => DateTime(2026, 12, 20, 20, 0);
    final recoveryCtrl = V3RecoveryController(
      useDb: false,
      clock: fixedClock,
      initialState: const V3RecoveryState(recoveryEnabled: true),
    );
    final taskCtrl = V3TaskController(
      useDb: false,
      clock: fixedClock,
      initialState: const V3TaskState(coinBalance: 50, lifetimePositivePoints: 12),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          v3RecoveryControllerProvider.overrideWith((ref) => recoveryCtrl),
          v3TaskControllerProvider.overrideWith((ref) => taskCtrl),
          endriamProvider.overrideWith(
            (ref) => EndriamNotifier(
              ref,
              useDb: false,
              initialState: const EndriamState(
                loading: false,
                rescueTasks: [
                  RescueTask(id: 'rt1', title: 'Drink cold water & walk', duration: '3m'),
                ],
              ),
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: EndriamTheme.build(AppThemePreset.obsidian),
          home: const Scaffold(body: V3SupportScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Removed sections (Evening Review, My Reasons, Need Urgent Help) are not rendered
    expect(find.byKey(const Key('btn_save_evening_review')), findsNothing);
    expect(find.text('Need Urgent Help?'), findsNothing);

    // 2. Press-and-hold Morning Pledge completes cleanly with midnight-safe date key
    await tester.longPress(find.byKey(const Key('btn_hold_pledge')));
    await tester.pumpAndSettle();
    expect(recoveryCtrl.state.pledgedToday, isTrue);
    expect(recoveryCtrl.state.isPledgedOn('2026-12-20'), isTrue);
    expect(recoveryCtrl.state.isPledgedOn('2026-12-21'), isFalse);
    expect(find.byKey(const Key('pledge_completed_badge')), findsOneWidget);

    // 3. 1-Tap SOS -> 60s Box Breathing -> Do-Instead -> Log Urge offline
    await tester.tap(find.byKey(const Key('btn_start_sos')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('sos_breathing_modal')), findsOneWidget);
    final skipBtn = find.byKey(const Key('btn_sos_skip_to_action'));
    await tester.ensureVisible(skipBtn);
    await tester.tap(skipBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sos_rescue_rt1')));
    await tester.enterText(find.byKey(const Key('field_sos_trigger')), 'Late night stress');
    await tester.tap(find.byKey(const Key('btn_sos_finish_log')));
    await tester.pumpAndSettle();

    expect(recoveryCtrl.state.urgeLogs.length, 1);
    expect(recoveryCtrl.state.urgeLogs.first.triggerNote, 'Late night stress');
    expect(recoveryCtrl.state.urgeLogs.first.rescueTaskId, 'rt1');
    expect(find.byKey(const Key('sos_breathing_modal')), findsNothing);
    expect(taskCtrl.state.lifetimePositivePoints, 12);
    expect(taskCtrl.state.coinBalance, 50);
  });
}
