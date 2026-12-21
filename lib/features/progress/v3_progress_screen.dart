import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/consistency_heatmap_card.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../domain/calculators/insights_calculator.dart';
import '../../domain/calculators/savings_calculator.dart';
import '../../domain/entities/v3_entities.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/app_providers.dart';
import '../../state/v3_recovery_controller.dart';
import '../../state/v3_task_controller.dart';
import '../settings/settings_screen.dart';

class V3ProgressScreen extends ConsumerStatefulWidget {
  const V3ProgressScreen({super.key});

  @override
  ConsumerState<V3ProgressScreen> createState() => _V3ProgressScreenState();
}

class _V3ProgressScreenState extends ConsumerState<V3ProgressScreen> {
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month, 1);
  }

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) {
          final sec = ctx.ec;
          final sl10n = AppLocalizations.of(ctx);
          return Scaffold(
            backgroundColor: sec.bg,
            appBar: AppBar(
              backgroundColor: sec.bg,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              shape: Border(bottom: BorderSide(color: sec.border, width: 1)),
              title: Text(
                sl10n.navSettings,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: sec.textPrimary,
                ),
              ),
            ),
            body: const SettingsScreen(),
          );
        },
      ),
    );
  }

  Future<void> _openDayBreakdownSheet(
    BuildContext context,
    String dateKey,
    DaySummary? summary,
  ) async {
    final ec = context.ec;
    final parsedDate = CalendarDateKey.toUtcMidnight(dateKey);
    final prettyDate = DateFormat('EEE, MMM d, yyyy').format(parsedDate);
    final status = summary?.status ?? CalendarDayStatus.none;

    final (statusLabel, statusColor) = switch (status) {
      CalendarDayStatus.clean => ('Strong Day', ec.accent),
      CalendarDayStatus.lapse => ('Mixed Day', const Color(0xFFD97706)),
      CalendarDayStatus.reset => ('Off-Track Day', const Color(0xFFEF4444)),
      CalendarDayStatus.none => ('No Activity Logged', ec.textMuted),
    };

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ec.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final items = summary?.items ?? const <DayActivityItem>[];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.65,
              ),
              child: Column(
                key: const Key('dot_calendar_day_breakdown_sheet'),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          prettyDate,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: ec.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        key: const Key('day_breakdown_status_badge'),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: statusColor.withValues(alpha: 0.55)),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Automatically calculated from your Today tab inputs.',
                    style: TextStyle(fontSize: 12, color: ec.textMuted),
                  ),
                  if (summary != null && !summary.isEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MiniCountPill(
                          label: 'Positive: ${summary.positiveTotal}',
                          color: ec.accent,
                        ),
                        if (summary.negativeTotal > 0)
                          _MiniCountPill(
                            label: 'Negative: ${summary.negativeTotal}',
                            color: const Color(0xFFD97706),
                          ),
                        if (summary.dailiesDoneCount > 0)
                          _MiniCountPill(
                            label: 'Dailies: ${summary.dailiesDoneCount}',
                            color: ec.textPrimary,
                          ),
                        if (summary.todosDoneCount > 0)
                          _MiniCountPill(
                            label: 'To-Dos: ${summary.todosDoneCount}',
                            color: ec.textPrimary,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (_, __) => Divider(height: 12, color: ec.border),
                        itemBuilder: (_, i) {
                          final item = items[i];
                          final timeStr = DateFormat('HH:mm').format(
                            DateTime.fromMillisecondsSinceEpoch(item.timestampMs),
                          );
                          final badgeColor =
                              item.isPositive ? ec.accent : const Color(0xFFD97706);
                          return Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: badgeColor,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: ec.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '${item.kindLabel} · $timeStr',
                                      style: TextStyle(fontSize: 11, color: ec.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              if (item.deltaCoins != 0)
                                Text(
                                  item.deltaCoins > 0
                                      ? '+${item.deltaCoins}'
                                      : '${item.deltaCoins}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: badgeColor,
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: ec.surfaceSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ec.border),
                      ),
                      child: Text(
                        'No habits, dailies, or to-dos were logged on this date.',
                        style: TextStyle(fontSize: 12.5, color: ec.textMuted),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final rec = ref.watch(v3RecoveryControllerProvider);
    final taskState = ref.watch(v3TaskControllerProvider);
    final settings = ref.watch(settingsProvider);
    final todayKey = ref.read(v3TaskControllerProvider.notifier).todayKey;

    final daySummaries = InsightsCalculator.buildDaySummaries(
      completions: taskState.completions,
      tasks: taskState.tasks,
      coinLedger: taskState.coinLedger,
      legacyReviews: rec.reviews,
    );
    final dayStatusMap = {
      for (final e in daySummaries.entries)
        if (e.value.status != CalendarDayStatus.none) e.key: e.value.status,
    };
    final stats = InsightsCalculator.computeStats(
      dayStatusMap: dayStatusMap,
      urgeLogs: rec.urgeLogs,
      todayKey: todayKey,
    );

    final now = DateTime.now();
    final isCurrentMonth =
        _visibleMonth.year == now.year && _visibleMonth.month == now.month;

    return Scaffold(
      backgroundColor: ec.bg,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          // 1. Friendly empty / sparse guidance banner
          if (stats.isEmpty)
            _SectionCard(
              key: const Key('progress_empty_card'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.insightsEmptyTitle,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: ec.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Log habits, dailies, or to-dos on Today — your calendar, heatmap, and streaks update automatically.',
                    style: TextStyle(fontSize: 12.5, color: ec.textMuted, height: 1.4),
                  ),
                ],
              ),
            )
          else if (stats.isSparse)
            Container(
              key: const Key('progress_sparse_banner'),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ec.accentSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ec.accent.withValues(alpha: 0.45)),
              ),
              child: Text(
                'Keep logging Today inputs to build deeper streak trends.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: ec.accent,
                ),
              ),
            ),

          if (stats.isEmpty) const SizedBox(height: 12),

          // 2. 4-Week Consistency Heatmap (live v3 data, respects Settings HeatmapStyle)
          if (settings.showHeatmap) ...[
            const ConsistencyHeatmapCard(),
            const SizedBox(height: 14),
          ],

          // 3. Auto-Status Monthly Dot Calendar
          _SectionCard(
            key: const Key('dot_calendar_card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Activity Calendar',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: ec.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('btn_cal_prev_month'),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() {
                        _visibleMonth =
                            DateTime(_visibleMonth.year, _visibleMonth.month - 1, 1);
                      }),
                      icon: EndriamIcon(
                        LucideGlyph.chevronLeft,
                        size: 16,
                        color: ec.textMuted,
                      ),
                    ),
                    Text(
                      DateFormat('MMM yyyy').format(_visibleMonth),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: ec.textPrimary,
                      ),
                    ),
                    IconButton(
                      key: const Key('btn_cal_next_month'),
                      visualDensity: VisualDensity.compact,
                      onPressed: isCurrentMonth
                          ? null
                          : () => setState(() {
                                _visibleMonth = DateTime(
                                  _visibleMonth.year,
                                  _visibleMonth.month + 1,
                                  1,
                                );
                              }),
                      icon: EndriamIcon(
                        LucideGlyph.chevronRight,
                        size: 16,
                        color: isCurrentMonth
                            ? ec.textMuted.withValues(alpha: 0.25)
                            : ec.textMuted,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Auto-colored from your Today inputs. Tap any date for its breakdown.',
                  style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                ),
                const SizedBox(height: 10),
                _MonthDotGrid(
                  month: _visibleMonth,
                  todayKey: todayKey,
                  dayStatusMap: dayStatusMap,
                  onTapDay: (dk) => _openDayBreakdownSheet(context, dk, daySummaries[dk]),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _LegendDot(color: ec.accent, label: 'Strong Day'),
                    const _LegendDot(color: Color(0xFFD97706), label: 'Mixed'),
                    const _LegendDot(color: Color(0xFFEF4444), label: 'Off-Track'),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 4. Simple Statistics
          _SectionCard(
            key: const Key('simple_stats_card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Overview',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: ec.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: 'Strong Days',
                        value: '${stats.cleanDays}',
                        accent: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatTile(
                        label: l10n.insightsCurrentStreakLabel,
                        value: '${stats.currentCleanStreak}d',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: l10n.insightsBestStreakLabel,
                        value: '${stats.bestCleanStreak}d',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatTile(
                        label: l10n.insightsCleanRatio30dLabel,
                        value: stats.trackedDays30d == 0
                            ? '—'
                            : '${(stats.cleanRatio30d * 100).round()}%',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 5. Redesigned Savings Calculator (Hero Saved + Non-Clipping Growth Projections)
          Builder(
            builder: (context) {
              final units = rec.savingsUnits.isNotEmpty
                  ? rec.savingsUnits
                  : (rec.savingsDailyRate > 0
                      ? [
                          SavingsUnitConfig(
                            id: 'legacy',
                            unitLabel: rec.savingsUnitLabel,
                            dailyRate: rec.savingsDailyRate,
                          ),
                        ]
                      : const <SavingsUnitConfig>[]);
              return _SectionCard(
                key: const Key('savings_calculator_card'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.savingsTitle,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: ec.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Based on ${stats.cleanDays} strong ${stats.cleanDays == 1 ? 'day' : 'days'} logged',
                                style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          key: const Key('btn_manage_savings_units'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () => _openSettings(context),
                          child: Text(
                            l10n.navSettings,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: ec.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (units.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: ec.surfaceSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ec.border),
                        ),
                        child: Text(
                          'Add a savings unit (LKR, USD, hours, or custom) in Settings to track how your consistency compounds over time.',
                          style: TextStyle(fontSize: 12, color: ec.textMuted, height: 1.4),
                        ),
                      )
                    else
                      for (final u in units) ...[
                        Builder(
                          builder: (_) {
                            final est = SavingsCalculator.calculate(
                              elapsed: Duration(days: stats.cleanDays),
                              dailyRate: u.dailyRate,
                              unitLabel: u.unitLabel,
                            );
                            final unitTitle =
                                u.unitLabel.isEmpty ? 'Daily Savings' : u.unitLabel;
                            return Container(
                              key: Key('savings_unit_summary_${u.id}'),
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: ec.surfaceSoft,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: ec.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          unitTitle,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: ec.textPrimary,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: ec.surface,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: ec.border),
                                        ),
                                        child: Text(
                                          '${est.formatAmount(u.dailyRate)} / day',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: ec.textMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            est.formatAmount(est.totalSaved),
                                            style: TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                              color: ec.accent,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'saved so far',
                                        style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ec.surface,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: ec.border),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _ProjectionCol(
                                            horizon: '7 Days',
                                            value: est.formatAmount(est.weeklyProjected),
                                          ),
                                        ),
                                        Container(width: 1, height: 24, color: ec.border),
                                        Expanded(
                                          child: _ProjectionCol(
                                            horizon: '30 Days',
                                            value: est.formatAmount(est.monthlyProjected),
                                          ),
                                        ),
                                        Container(width: 1, height: 24, color: ec.border),
                                        Expanded(
                                          child: _ProjectionCol(
                                            horizon: '1 Year',
                                            value: est.formatAmount(est.yearlyProjected),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MonthDotGrid extends StatelessWidget {
  final DateTime month;
  final String todayKey;
  final Map<String, CalendarDayStatus> dayStatusMap;
  final ValueChanged<String> onTapDay;

  const _MonthDotGrid({
    required this.month,
    required this.todayKey,
    required this.dayStatusMap,
    required this.onTapDay,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final weekdayLabels = List.generate(7, (i) {
      final monday = DateTime(2024, 1, 1 + i);
      final short = DateFormat.E(localeTag).format(monday);
      return short.isNotEmpty ? short.substring(0, 1).toUpperCase() : '?';
    });
    final firstWeekday = DateTime(month.year, month.month, 1).weekday; // 1=Mon..7=Sun
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = firstWeekday - 1;
    final totalCells = leadingBlanks + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Column(
      children: [
        Row(
          children: [
            for (final d in weekdayLabels)
              Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: ec.textMuted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var r = 0; r < rows; r++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final cellIndex = r * 7 + c;
                        final dayNum = cellIndex - leadingBlanks + 1;
                        if (dayNum < 1 || dayNum > daysInMonth) {
                          return const SizedBox(height: 36);
                        }
                        final dk = CalendarDateKey.fromDate(
                          DateTime(month.year, month.month, dayNum),
                        );
                        final status = dayStatusMap[dk] ?? CalendarDayStatus.none;
                        final isToday = dk == todayKey;
                        final isFuture = dk.compareTo(todayKey) > 0;
                        final dotColor = switch (status) {
                          CalendarDayStatus.clean => ec.accent,
                          CalendarDayStatus.lapse => const Color(0xFFD97706),
                          CalendarDayStatus.reset => const Color(0xFFEF4444),
                          CalendarDayStatus.none => Colors.transparent,
                        };
                        return InkWell(
                          key: Key('cal_day_$dk'),
                          borderRadius: BorderRadius.circular(10),
                          onTap: isFuture ? null : () => onTapDay(dk),
                          child: Container(
                            height: 36,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: isToday ? ec.accentSoft : ec.surfaceSoft,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isToday ? ec.accent : ec.border,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$dayNum',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: isFuture
                                        ? ec.textMuted.withValues(alpha: 0.35)
                                        : (isToday ? ec.accent : ec.textPrimary),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: dotColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MiniCountPill extends StatelessWidget {
  final String label;
  final Color color;
  const _MiniCountPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: ec.surfaceSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

class _ProjectionCol extends StatelessWidget {
  final String horizon;
  final String value;
  const _ProjectionCol({required this.horizon, required this.value});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        children: [
          Text(
            horizon,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: ec.textMuted),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: ec.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(fontSize: 11, color: ec.textMuted)),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final bool accent;
  const _StatTile({required this.label, required this.value, this.accent = false});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent ? ec.accentSoft : ec.surfaceSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent ? ec.accent.withValues(alpha: 0.45) : ec.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: accent ? ec.accent : ec.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: ec.textMuted),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ec.border),
      ),
      child: child,
    );
  }
}
