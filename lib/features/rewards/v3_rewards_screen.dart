import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/companion_avatar.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../core/widgets/endriam_snackbar.dart';
import '../../domain/calculators/coin_rules_engine.dart';
import '../../domain/entities/v3_entities.dart';
import '../../l10n/generated/app_localizations.dart';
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
          // 1. Coin Balance + 5-Stage Companion Avatar Card (larger tree, clean background, style moved to Settings)
          Container(
            key: const Key('rewards_avatar_card'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ec.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ec.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CompanionAvatar(
                  stage: avatar.stage,
                  style: settings.companionTreeStyle,
                  size: 124,
                  accentColor: ec.accent,
                  surfaceColor: ec.surfaceSoft,
                ),
                const SizedBox(height: 10),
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
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.avatarNeverRegresses,
                    style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                  ),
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
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    avatar.nextStageThreshold == null
                        ? l10n.avatarMaxStageReached(avatar.lifetimePoints)
                        : l10n.avatarPointsProgress(
                            avatar.lifetimePoints,
                            avatar.nextStageThreshold!,
                          ),
                    style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 2. Custom Real-Life Rewards Shop
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.rewardsShopTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: ec.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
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
                        showEndriamSnackBar(context, msg, isWarning: !res.success);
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
                      elapsed: longestElapsed,
                      onClaim: () async {
                        final coins = await controller.claimMilestone(tier);
                        if (coins > 0 && context.mounted) {
                          showEndriamSnackBar(context, l10n.coinsEarned(coins), isWarning: false);
                        }
                      },
                      onLockedTap: () {
                        final label = _milestoneLabel(l10n, tier.id);
                        if (longestElapsed <= Duration.zero) {
                          showEndriamSnackBar(
                            context,
                            '$label — ${l10n.rewardsMilestoneLocked}',
                            isWarning: true,
                          );
                        } else {
                          final rem = tier.threshold - longestElapsed;
                          final d = rem.inDays;
                          final h = rem.inHours % 24;
                          final remStr = d > 0 ? '${d}d ${h}h' : '${h}h';
                          showEndriamSnackBar(
                            context,
                            '$label (${l10n.rewardsMilestoneLocked}) • $remStr left',
                            isWarning: true,
                          );
                        }
                      },
                      onClaimedTap: () {
                        final label = _milestoneLabel(l10n, tier.id);
                        showEndriamSnackBar(
                          context,
                          '$label — ${l10n.rewardsMilestoneClaimed} (+${tier.coinReward})',
                          isWarning: false,
                        );
                      },
                    ),
                ],
              );
            },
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
  final Duration elapsed;
  final VoidCallback onClaim;
  final VoidCallback onLockedTap;
  final VoidCallback onClaimedTap;

  const _MilestoneTile({
    required this.width,
    required this.tier,
    required this.label,
    required this.claimed,
    required this.unlocked,
    required this.elapsed,
    required this.onClaim,
    required this.onLockedTap,
    required this.onClaimedTap,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final canClaim = unlocked && !claimed;
    final progress = tier.threshold.inSeconds > 0
        ? (elapsed.inSeconds / tier.threshold.inSeconds).clamp(0.0, 1.0)
        : 0.0;
    final pct = (progress * 100).round();

    return SizedBox(
      width: width,
      child: Material(
        color: canClaim ? ec.accentSoft : (claimed ? ec.surface : ec.surfaceSoft),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: canClaim ? ec.accent : ec.border,
            width: canClaim ? 1.5 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('milestone_tile_${tier.id}'),
          onTap: canClaim ? onClaim : (claimed ? onClaimedTap : onLockedTap),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: (claimed || canClaim)
                            ? ec.accent.withValues(alpha: 0.16)
                            : ec.border.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        claimed
                            ? Icons.check_circle_rounded
                            : (canClaim ? Icons.card_giftcard_rounded : Icons.lock_outline_rounded),
                        size: 16,
                        color: (claimed || canClaim) ? ec.accent : ec.textMuted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: (claimed || canClaim) ? ec.textPrimary : ec.textMuted,
                        ),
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
                else ...[
                  Text(
                    claimed
                        ? '${l10n.rewardsMilestoneClaimed} (+${tier.coinReward})'
                        : '${l10n.rewardsMilestoneLocked} (+${tier.coinReward}) • $pct%',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: claimed ? FontWeight.w700 : FontWeight.w600,
                      color: claimed ? ec.accent : ec.textMuted,
                    ),
                  ),
                  if (!unlocked) ...[
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: ec.border,
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFD97706)),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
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
