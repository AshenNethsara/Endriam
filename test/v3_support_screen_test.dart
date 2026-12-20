import 'package:endriam/core/theme/endriam_theme.dart';
import 'package:endriam/data/models/models.dart';
import 'package:endriam/domain/entities/v3_entities.dart';
import 'package:endriam/features/support/v3_support_screen.dart';
import 'package:endriam/l10n/generated/app_localizations.dart';
import 'package:endriam/state/app_providers.dart';
import 'package:endriam/state/v3_recovery_controller.dart';
import 'package:endriam/state/v3_task_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Phase 4 Recovery: SOS offline flow, Morning Pledge with top 3 reasons, Evening Review Lapse keeps progress, Reasons reorder', (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    DateTime fixedClock() => DateTime(2026, 12, 20, 20, 0);
    final recoveryCtrl = V3RecoveryController(
      useDb: false,
      clock: fixedClock,
      initialState: V3RecoveryState(
        recoveryEnabled: true,
        reasons: [
          PersonalReason(id: 'r1', text: 'Clear focus for studies', sortOrder: 0, createdAtMs: 1),
          PersonalReason(id: 'r2', text: 'Better sleep quality', sortOrder: 1, createdAtMs: 2),
          PersonalReason(id: 'r3', text: 'Stay present with family', sortOrder: 2, createdAtMs: 3),
        ],
      ),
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

    // 1. Top 3 reasons appear in Morning Pledge
    expect(find.text('• Clear focus for studies'), findsOneWidget);
    expect(find.text('• Better sleep quality'), findsOneWidget);
    expect(find.text('• Stay present with family'), findsOneWidget);

    // 2. Press-and-hold Morning Pledge completes cleanly
    await tester.longPress(find.byKey(const Key('btn_hold_pledge')));
    await tester.pumpAndSettle();
    expect(recoveryCtrl.state.pledgedToday, isTrue);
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

    // Wait for SOS snackbar to dismiss, then scroll Evening Review into view
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // 4. Evening Review (Lapse + Hard) saves cleanly and NEVER lowers total progress
    final lapseChip = find.byKey(const Key('review_lapse_chip'));
    await tester.ensureVisible(lapseChip);
    await tester.pumpAndSettle();
    await tester.tap(lapseChip);
    await tester.tap(find.byKey(const Key('review_hard_chip')));
    final saveReviewBtn = find.byKey(const Key('btn_save_evening_review'));
    await tester.ensureVisible(saveReviewBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveReviewBtn);
    await tester.pumpAndSettle();

    expect(recoveryCtrl.state.reviewForDate('2026-12-20')?.outcome, ReviewOutcome.lapse);
    expect(taskCtrl.state.lifetimePositivePoints, 12);
    expect(taskCtrl.state.coinBalance, 50);

    // 5. Reordering reason #2 up moves it to index 0
    final upBtn = find.byKey(const Key('reason_up_r2'));
    await tester.ensureVisible(upBtn);
    await tester.tap(upBtn);
    await tester.pumpAndSettle();
    expect(recoveryCtrl.state.reasons.first.id, 'r2');

    // 6. Urgent Help card is visible
    final urgentCard = find.byKey(const Key('urgent_help_card'));
    await tester.ensureVisible(urgentCard);
    expect(urgentCard, findsOneWidget);
  });
}
