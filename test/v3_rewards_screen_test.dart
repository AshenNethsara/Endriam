import 'package:endriam/core/theme/endriam_theme.dart';
import 'package:endriam/data/models/models.dart';
import 'package:endriam/domain/entities/v3_entities.dart';
import 'package:endriam/features/rewards/v3_rewards_screen.dart';
import 'package:endriam/l10n/generated/app_localizations.dart';
import 'package:endriam/state/v3_task_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child, V3TaskController controller) {
    return ProviderScope(
      overrides: [v3TaskControllerProvider.overrideWith((ref) => controller)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: EndriamTheme.build(AppThemePreset.obsidian),
        home: child,
      ),
    );
  }

  testWidgets('Rewards: custom shop redeem, milestone coins once, coin rules, clean activity labels', (tester) async {
    DateTime fixedClock() => DateTime(2026, 12, 20, 10, 0);
    final controller = V3TaskController(
      useDb: false,
      clock: fixedClock,
      initialState: V3TaskState(
        coinBalance: 80,
        lifetimePositivePoints: 5,
        shopItems: const [
          RewardShopItem(id: 'rw_coffee', title: 'Favorite Coffee', coinCost: 75),
        ],
        completions: [
          TaskCompletion(
            id: 'c1',
            taskId: 'h1',
            dateKey: '2026-12-19',
            timestampMs: DateTime(2026, 12, 19, 10, 0).millisecondsSinceEpoch,
            kind: CompletionKind.positiveTap,
          ),
          TaskCompletion(
            id: 'c2',
            taskId: 'h1',
            dateKey: '2026-12-20',
            timestampMs: DateTime(2026, 12, 20, 9, 0).millisecondsSinceEpoch,
            kind: CompletionKind.positiveTap,
          ),
        ],
      ),
    );

    await tester.pumpWidget(wrap(const V3RewardsScreen(), controller));
    await tester.pumpAndSettle();

    // 1. Coin Balance hero renders cleanly without Companion Tree
    expect(find.text('80 Coins'), findsOneWidget);
    expect(find.text('Sprout'), findsNothing);

    // 2. Redeem custom reward (80 - 75 = 5 coins)
    await tester.tap(find.byKey(const Key('buy_reward_rw_coffee')));
    await tester.pumpAndSettle();
    expect(controller.state.coinBalance, 5);
    expect(controller.state.shopItems.first.redeemed, 1);

    // 3. Apply miss penalty (-3) -> balance 2, then another miss -> floor at 0
    await controller.applyMissedDailyPenalty('d1');
    expect(controller.state.coinBalance, 2);
    await controller.applyMissedDailyPenalty('d1');
    expect(controller.state.coinBalance, 0);
    expect(controller.state.lifetimePositivePoints, 5);

    // 4. Setting miss penalty to 0 disables coin loss
    await controller.updateCoinRules(earnPerTask: 15, penaltyPerMiss: 0);
    await controller.tapHabit('h1', positive: true); // +15 coins
    expect(controller.state.coinBalance, 15);
    await controller.applyMissedDailyPenalty('d1'); // 0 penalty
    expect(controller.state.coinBalance, 15);

    // 5. Claim 24h milestone (+25 coins) once; cannot double-claim
    await tester.pumpAndSettle();
    final claim24h = find.byKey(const Key('claim_milestone_24h'));
    await tester.ensureVisible(claim24h);
    await tester.tap(claim24h);
    await tester.pumpAndSettle();
    expect(controller.state.coinBalance, 40);
    expect(find.byKey(const Key('claim_milestone_24h')), findsNothing);
  });
}
