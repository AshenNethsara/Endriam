import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/gamification/level_engine.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/consistency_heatmap_card.dart';
import '../../core/widgets/endriam_emblems.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../data/models/models.dart';
import '../../state/app_providers.dart';
import '../plan/plan_screen.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  Color _tierColor(EndriamColors ec, int tierIndex) => switch (tierIndex) {
        1 => ec.badgeEmerald,
        2 => ec.badgeSapphire,
        3 => ec.badgeViolet,
        4 => ec.badgeAmber,
        5 => ec.badgeCoral,
        _ => ec.badgeAmber,
      };

  void _showToast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
  }

  void _showRankGallery(BuildContext context, AppSettings settings, UserProgress progress) {
    final ec = context.ec;
    final currentTier = LevelEngine.currentTier(progress.level, settings.rankVibe);
    final tiers = [
      (1, 2, 'Lv.1–4', 'Days 1–14 • Onboarding Hook'),
      (2, 6, 'Lv.5–9', 'Weeks 3–6 • Early Consistency'),
      (3, 12, 'Lv.10–19', 'Day 66+ • Habit Automation'),
      (4, 24, 'Lv.20–34', 'Months 3–6 • Self-Regulation'),
      (5, 40, 'Lv.35–49', 'Months 6–12 • Deep Resilience'),
      (6, 50, 'Lv.50+', '1+ Year • Identity Mastery'),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: ec.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Logical 6-Tier Leveling System',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary)),
                    const SizedBox(height: 2),
                    Text('Curve: 100 × L^1.35 XP', style: TextStyle(fontSize: 11, color: ec.textMuted)),
                  ],
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('Close', style: TextStyle(color: ec.textMuted)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...tiers.map((t) {
              final info = LevelEngine.currentTier(t.$2, settings.rankVibe);
              final active = info.tierIndex == currentTier.tierIndex;
              final col = _tierColor(ec, t.$1);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: active ? ec.accentSoft : ec.surfaceSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: active ? ec.accent : ec.border),
                ),
                child: Row(
                  children: [
                    TierEmblem(tierIndex: t.$1, color: col, size: 38, style: settings.badgeStyle),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(info.title,
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ec.textPrimary)),
                              Text(t.$3,
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: ec.accent)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text('${t.$4} • ${LevelEngine.xpNeededForLevel(t.$2)} XP/lv',
                              style: TextStyle(fontSize: 10.5, color: ec.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ec = context.ec;
    final settings = ref.watch(settingsProvider);
    final data = ref.watch(endriamProvider);
    final p = data.progress;

    final tier = LevelEngine.currentTier(p.level, settings.rankVibe);
    final nextXp = LevelEngine.xpNeededForLevel(p.level);
    final xpPct = nextXp <= 0 ? 0.0 : (p.xp / nextXp).clamp(0.0, 1.0);
    final hasHabits = data.habits.isNotEmpty;
    final pacePct = (data.todayPace * 100).round();

    final badges = [
      ('shield_14', '14d Shield', '14 consecutive days protected', LucideGlyph.shieldCheck, ec.badgeEmerald),
      ('laser_eye', 'Laser Eye', 'Deep Focus Milestone', LucideGlyph.target, ec.badgeSapphire),
      ('iron_brake', 'Iron Brake', 'Impulse Control Mastery', LucideGlyph.zap, ec.badgeAmber),
      ('red_slayer', 'Red Slayer', 'Conquered an overdue Red-Task', LucideGlyph.flame, ec.badgeCoral),
    ];
    final earnedCount = badges.where((b) => p.unlockedBadges.contains(b.$1)).length;

    return Padding(
      key: const Key('today_zero_scroll_body'),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. HERO RANK / LEVEL / XP / COINS / 4 MASTERY BADGES CARD
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: ec.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ec.border),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        key: const Key('btn_rank_gallery'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _showRankGallery(context, settings, p),
                        child: Row(
                          children: [
                            TierEmblem(
                              tierIndex: tier.tierIndex,
                              color: _tierColor(ec, tier.tierIndex),
                              size: 40,
                              style: settings.badgeStyle,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          tier.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: ec.textPrimary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: ec.accentSoft,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          'Lv.${p.level}',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: ec.accent,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${p.xp}/$nextXp XP • Tap emblem',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 10.5, color: ec.textMuted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (settings.shopMode != ShopMode.xpOnly) ...[
                      const SizedBox(width: 6),
                      InkWell(
                        key: const Key('btn_today_coins'),
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => showRewardShopSheet(context, ref),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: ec.warnSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const MintedCoinIcon(size: 16),
                              const SizedBox(width: 4),
                              Text(
                                '${p.coins}',
                                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: ec.warn),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (settings.missedRule == MissedDayRule.hp) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: ec.redTask.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            EndriamIcon(LucideGlyph.heart, size: 12, color: ec.redTask),
                            const SizedBox(width: 4),
                            Text(
                              '${p.hp}',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: ec.redTask),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: xpPct,
                    minHeight: 6,
                    backgroundColor: ec.surfaceSoft,
                    valueColor: AlwaysStoppedAnimation(ec.accent),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        for (final b in badges) ...[
                          MasteryBadgeWidget(
                            glyph: b.$4,
                            color: b.$5,
                            tooltip: '${p.unlockedBadges.contains(b.$1) ? "Unlocked" : "Locked"}: ${b.$2} — ${b.$3}',
                            unlocked: p.unlockedBadges.contains(b.$1),
                            size: 31,
                            style: settings.badgeStyle,
                            onTap: () => _showToast(
                              context,
                              '${p.unlockedBadges.contains(b.$1) ? "Unlocked" : "Locked"}: ${b.$2} — ${b.$3}',
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                    Text(
                      '$earnedCount/${badges.length} Earned',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: ec.textMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 2. ADAPTIVE KPI ROW (NO QUEST · PACE ONLY WHEN HABITS EXIST · SAME STREAK STYLE FULL-WIDTH ON 0 HABITS)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              Expanded(
                child: _KpiTile(
                  key: const Key('kpi_streak_tile'),
                  label: 'Streak',
                  value: '${p.streakDays}d',
                  sub: switch (settings.missedRule) {
                    MissedDayRule.grace => 'Shield Grace',
                    MissedDayRule.finch => 'Gentle',
                    MissedDayRule.hp => 'HP Mode',
                  },
                  glyph: LucideGlyph.flame,
                  accentColor: ec.accent,
                ),
              ),
              if (hasHabits) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiTile(
                    key: const Key('kpi_pace_tile'),
                    label: 'Pace',
                    value: '$pacePct%',
                    progress: data.todayPace,
                    glyph: LucideGlyph.zap,
                    accentColor: ec.accent,
                  ),
                ),
              ],
            ],
          ),
          ),
          const SizedBox(height: 10),

          // 3. EXACT UNTOUCHED 4-WEEK CONSISTENCY HEATMAP (FILLS REMAINING HEIGHT WITH ZERO SCROLL)
          if (settings.showHeatmap)
            const Expanded(
              child: ConsistencyHeatmapCard(expandToFill: true),
            )
          else
            const Spacer(),
          const SizedBox(height: 10),

          // 4. FOCUS RESCUE & WISDOM SHORTCUT CARD
          InkWell(
            key: const Key('btn_warmup_train'),
            borderRadius: BorderRadius.circular(16),
            onTap: () => ref.read(activeTabProvider.notifier).state = 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: ec.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ec.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Focus Rescue & Wisdom',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: ec.textPrimary)),
                        const SizedBox(height: 2),
                        Text('Do-Instead tasks & 1,591 quotes ready',
                            style: TextStyle(fontSize: 11, color: ec.textMuted)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: ec.accentSoft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text('Start →',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: ec.accent)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final double? progress;
  final LucideGlyph glyph;
  final Color accentColor;

  const _KpiTile({
    super.key,
    required this.label,
    required this.value,
    this.sub,
    this.progress,
    required this.glyph,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: ec.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: ec.textMuted)),
              EndriamIcon(glyph, size: 13, color: accentColor, strokeWidth: 2.1),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: accentColor)),
              if (sub != null)
                Flexible(
                  child: Text(
                    sub!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, color: ec.textMuted),
                  ),
                ),
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress!.clamp(0.0, 1.0),
                minHeight: 4,
                backgroundColor: ec.surfaceSoft,
                valueColor: AlwaysStoppedAnimation(accentColor),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
