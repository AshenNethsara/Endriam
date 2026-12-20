import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/companion_avatar.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../domain/calculators/coin_rules_engine.dart';
import '../../domain/entities/v3_entities.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../data/models/models.dart';
import '../../state/app_providers.dart';
import '../../state/v3_task_controller.dart';

class V3RewardsScreen extends ConsumerWidget {
  const V3RewardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final taskState = ref.watch(v3TaskControllerProvider);
    final controller = ref.read(v3TaskControllerProvider.notifier);
    final settings = ref.watch(settingsProvider);
    final settingsCtrl = ref.read(settingsProvider.notifier);
    final avatar = taskState.avatarProgress;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final longestElapsed = taskState.longestQuitElapsed(nowMs);
    final awarded = taskState.awardedMilestonesByTask[V3TaskController.globalMilestoneScope] ??
        const <String>{};

    return Scaffold(
      backgroundColor: ec.bg,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          // 1. Coin Balance + 5-Stage Companion Avatar Card
          Container(
            key: const Key('rewards_avatar_card'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ec.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ec.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      key: const Key('companion_avatar_tap'),
                      onTap: () => _showTreeStyleSheet(
                        context,
                        stage: avatar.stage,
                        current: settings.companionTreeStyle,
                        onSelect: (style) => settingsCtrl.update(
                          settings.copyWith(companionTreeStyle: style),
                        ),
                      ),
                      child: CompanionAvatar(
                        stage: avatar.stage,
                        style: settings.companionTreeStyle,
                        size: 88,
                        accentColor: ec.accent,
                        surfaceColor: ec.surfaceSoft,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _stageLabel(l10n, avatar.stage),
                                  key: const Key('avatar_stage_label'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: ec.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                key: const Key('rewards_coin_balance'),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: ec.accentSoft,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: ec.accent),
                                ),
                                child: Text(
                                  '${taskState.coinBalance} ${l10n.coinsLabel}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: ec.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.avatarNeverRegresses,
                            style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: avatar.progressToNext,
                              minHeight: 7,
                              backgroundColor: ec.surfaceSoft,
                              valueColor: AlwaysStoppedAnimation<Color>(ec.accent),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            avatar.nextStageThreshold == null
                                ? l10n.avatarMaxStageReached(avatar.lifetimePoints)
                                : l10n.avatarPointsProgress(
                                    avatar.lifetimePoints,
                                    avatar.nextStageThreshold!,
                                  ),
                            style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: ec.border),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      'Tree style',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: ec.textMuted,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Row(
                        children: [
                          for (final style in CompanionTreeStyle.values) ...[
                            if (style != CompanionTreeStyle.values.first) const SizedBox(width: 6),
                            Expanded(
                              child: _TreeStylePill(
                                key: Key('tree_style_${style.name}'),
                                label: CompanionAvatar.labelForStyle(style),
                                selected: settings.companionTreeStyle == style,
                                onTap: () => settingsCtrl.update(
                                  settings.copyWith(companionTreeStyle: style),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 2. Custom Real-Life Rewards Shop
          Row(
            children: [
              Text(
                l10n.rewardsShopTitle,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: ec.textPrimary,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                key: const Key('btn_add_reward'),
                onPressed: () => _showAddRewardSheet(context, ref),
                icon: EndriamIcon(LucideGlyph.plus, size: 15, color: ec.accent),
                label: Text(l10n.rewardsAddButton, style: TextStyle(color: ec.accent)),
              ),
            ],
          ),
          if (taskState.shopItems.isEmpty)
            _QuietCard(
              child: Text(
                l10n.sectionEmptyHint,
                style: TextStyle(fontSize: 12.5, color: ec.textMuted),
              ),
            )
          else
            for (final item in taskState.shopItems)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: ec.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ec.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: ec.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${item.coinCost} ${l10n.coinsLabel}  •  ${l10n.rewardsRedeemedCount(item.redeemed)}',
                            style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: Key('delete_reward_${item.id}'),
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                      padding: EdgeInsets.zero,
                      icon: EndriamIcon(LucideGlyph.trash, size: 16, color: ec.textMuted),
                      onPressed: () => controller.deleteShopItem(item.id),
                    ),
                    const SizedBox(width: 4),
                    FilledButton(
                      key: Key('buy_reward_${item.id}'),
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            taskState.coinBalance >= item.coinCost ? ec.accent : ec.surfaceSoft,
                        foregroundColor:
                            taskState.coinBalance >= item.coinCost ? ec.bg : ec.textMuted,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      ),
                      onPressed: () async {
                        final res = await controller.redeemShopItem(item.id);
                        if (!context.mounted) return;
                        final msg = res.success
                            ? l10n.rewardsRedeemedToast(item.title)
                            : l10n.rewardsInsufficientCoins(item.coinCost - taskState.coinBalance);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
                          );
                      },
                      child: Text(
                        l10n.rewardsBuyButton,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),

          const SizedBox(height: 20),

          // 3. Milestone Coins (24h, 3d, 1w, 2w, 1m, 90d, 1y)
          Text(
            l10n.rewardsMilestonesTitle,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: ec.textPrimary),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = ((constraints.maxWidth - 10) / 2).clamp(136.0, 260.0);
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final tier in CoinRulesEngine.milestones)
                    _MilestoneTile(
                      width: tileWidth,
                      tier: tier,
                      label: _milestoneLabel(l10n, tier.id),
                      claimed: awarded.contains(tier.id),
                      unlocked: longestElapsed >= tier.threshold,
                      onClaim: () async {
                        final coins = await controller.claimMilestone(tier);
                        if (coins > 0 && context.mounted) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(l10n.coinsEarned(coins)),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                        }
                      },
                    ),
                ],
              );
            },
          ),

          const SizedBox(height: 20),

          // 4. Configurable Coin Rules (+10 earn, -3 miss, 0 = off)
          Text(
            l10n.rewardsCoinRulesTitle,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: ec.textPrimary),
          ),
          const SizedBox(height: 8),
          _QuietCard(
            child: Column(
              children: [
                _RuleStepperRow(
                  key: const Key('stepper_earn_coins'),
                  label: l10n.rewardsCoinEarnLabel,
                  value: taskState.coinConfig.earnPerTask,
                  min: 1,
                  max: 100,
                  onChanged: (v) => controller.updateCoinRules(
                    earnPerTask: v,
                    penaltyPerMiss: taskState.coinConfig.penaltyPerMiss,
                  ),
                ),
                Divider(height: 16, color: ec.border),
                _RuleStepperRow(
                  key: const Key('stepper_penalty_coins'),
                  label: l10n.rewardsCoinPenaltyLabel,
                  value: taskState.coinConfig.penaltyPerMiss,
                  min: 0,
                  max: 50,
                  onChanged: (v) => controller.updateCoinRules(
                    earnPerTask: taskState.coinConfig.earnPerTask,
                    penaltyPerMiss: v,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 5. Recent Coin Activity
          Text(
            l10n.rewardsLedgerTitle,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: ec.textPrimary),
          ),
          const SizedBox(height: 8),
          if (taskState.coinLedger.isEmpty)
            _QuietCard(
              child: Text(
                l10n.rewardsLedgerEmpty,
                style: TextStyle(fontSize: 12.5, color: ec.textMuted),
              ),
            )
          else
            _QuietCard(
              child: Column(
                children: [
                  for (final entry in taskState.coinLedger.take(8))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.reason,
                              style: TextStyle(fontSize: 12.5, color: ec.textPrimary),
                            ),
                          ),
                          Text(
                            entry.amount >= 0 ? '+${entry.amount}' : '${entry.amount}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: entry.amount >= 0 ? ec.accent : ec.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _stageLabel(AppLocalizations l10n, AvatarStage stage) => switch (stage) {
        AvatarStage.seed => l10n.avatarStageSeed,
        AvatarStage.sprout => l10n.avatarStageSprout,
        AvatarStage.sapling => l10n.avatarStageSapling,
        AvatarStage.youngTree => l10n.avatarStageYoungTree,
        AvatarStage.strongTree => l10n.avatarStageStrongTree,
      };

  static String _milestoneLabel(AppLocalizations l10n, String id) => switch (id) {
        '24h' => l10n.milestone24h,
        '3d' => l10n.milestone3d,
        '1w' => l10n.milestone1w,
        '2w' => l10n.milestone2w,
        '1m' => l10n.milestone1m,
        '90d' => l10n.milestone90d,
        '1y' => l10n.milestone1y,
        _ => id,
      };

  Future<void> _showAddRewardSheet(BuildContext context, WidgetRef ref) async {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final titleCtrl = TextEditingController();
    final costCtrl = TextEditingController(text: '75');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ec.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.rewardsAddButton,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ec.textPrimary),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('field_reward_title'),
              controller: titleCtrl,
              decoration: InputDecoration(
                labelText: l10n.rewardsRewardTitleLabel,
                hintText: l10n.rewardsRewardTitleHint,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('field_reward_cost'),
              controller: costCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.rewardsCostLabel),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('btn_save_reward'),
                onPressed: () async {
                  final cost = int.tryParse(costCtrl.text.trim()) ?? 0;
                  if (titleCtrl.text.trim().isEmpty || cost <= 0) return;
                  await ref.read(v3TaskControllerProvider.notifier).addShopItem(
                        title: titleCtrl.text,
                        coinCost: cost,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: Text(l10n.actionSave),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MilestoneTile extends StatelessWidget {
  final double width;
  final MilestoneTier tier;
  final String label;
  final bool claimed;
  final bool unlocked;
  final VoidCallback onClaim;

  const _MilestoneTile({
    required this.width,
    required this.tier,
    required this.label,
    required this.claimed,
    required this.unlocked,
    required this.onClaim,
  });

  static (PhosphorDuotoneIconData, Color) _badgeVisual(String id) => switch (id) {
        '24h' => (PhosphorIconsDuotone.sunHorizon, const Color(0xFFF59E0B)),
        '3d' => (PhosphorIconsDuotone.fire, const Color(0xFFF97316)),
        '1w' => (PhosphorIconsDuotone.shieldCheck, const Color(0xFF10B981)),
        '2w' => (PhosphorIconsDuotone.compass, const Color(0xFF06B6D4)),
        '1m' => (PhosphorIconsDuotone.medal, const Color(0xFF6366F1)),
        '90d' => (PhosphorIconsDuotone.trophy, const Color(0xFFEAB308)),
        '1y' => (PhosphorIconsDuotone.crown, const Color(0xFFF59E0B)),
        _ => (PhosphorIconsDuotone.star, const Color(0xFF10B981)),
      };

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final canClaim = unlocked && !claimed;
    final (badgeIcon, tierColor) = _badgeVisual(tier.id);
    final activeColor = (claimed || canClaim) ? tierColor : tierColor.withValues(alpha: 0.55);

    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: canClaim ? ec.accentSoft : ec.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: (claimed || canClaim) ? tierColor.withValues(alpha: 0.7) : ec.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tierColor.withValues(alpha: (claimed || canClaim) ? 0.18 : 0.09),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: tierColor.withValues(alpha: (claimed || canClaim) ? 0.45 : 0.2),
                  ),
                ),
                alignment: Alignment.center,
                child: PhosphorIcon(
                  badgeIcon,
                  size: 20,
                  color: activeColor,
                  duotoneSecondaryOpacity: 0.28,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: ec.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (canClaim)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: Key('claim_milestone_${tier.id}'),
                style: FilledButton.styleFrom(
                  backgroundColor: ec.accent,
                  foregroundColor: ec.bg,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                ),
                onPressed: onClaim,
                child: Text(
                  l10n.rewardsMilestonesClaim(tier.coinReward),
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            )
          else
            Text(
              claimed
                  ? '${l10n.rewardsMilestoneClaimed} (+${tier.coinReward})'
                  : '${l10n.rewardsMilestoneLocked} (+${tier.coinReward})',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: claimed ? FontWeight.w700 : FontWeight.w500,
                color: claimed ? ec.accent : ec.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}

class _RuleStepperRow extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const _RuleStepperRow({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Row(
      children: [
        Expanded(
          child: Text(label, style: TextStyle(fontSize: 13, color: ec.textPrimary)),
        ),
        IconButton(
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline, size: 20),
        ),
        SizedBox(
          width: 30,
          child: Center(
            child: Text(
              '$value',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: ec.accent),
            ),
          ),
        ),
        IconButton(
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline, size: 20),
        ),
      ],
    );
  }
}

class _QuietCard extends StatelessWidget {
  final Widget child;
  const _QuietCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ec.border),
      ),
      child: child,
    );
  }
}


void _showTreeStyleSheet(
  BuildContext context, {
  required AvatarStage stage,
  required CompanionTreeStyle current,
  required ValueChanged<CompanionTreeStyle> onSelect,
}) {
  final ec = context.ec;
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: ec.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Choose Companion Tree Style',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: ec.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Switch anytime without affecting your growth progress.',
              style: TextStyle(fontSize: 12, color: ec.textMuted),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                for (final style in CompanionTreeStyle.values) ...[
                  if (style != CompanionTreeStyle.values.first) const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        onSelect(style);
                        Navigator.of(ctx).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                        decoration: BoxDecoration(
                          color: style == current ? ec.accentSoft : ec.surfaceSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: style == current ? ec.accent : ec.border,
                            width: style == current ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            CompanionAvatar(
                              stage: stage,
                              style: style,
                              size: 68,
                              accentColor: ec.accent,
                              surfaceColor: ec.surface,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              CompanionAvatar.labelForStyle(style),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: style == current ? ec.accent : ec.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _TreeStylePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TreeStylePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Material(
      color: selected ? ec.accentSoft : ec.surfaceSoft,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? ec.accent : ec.border,
              width: selected ? 1.3 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? ec.accent : ec.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
