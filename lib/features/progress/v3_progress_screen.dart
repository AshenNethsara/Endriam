import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../domain/calculators/insights_calculator.dart';
import '../../domain/calculators/savings_calculator.dart';
import '../../domain/entities/v3_entities.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/v3_recovery_controller.dart';
import '../patterns/patterns_screen.dart';

/// Phase 5 Progress Tab:
/// - Sub-tab 0: Insights (Dot Calendar with tap-to-edit, Clean Streak & 30d Clean Ratio,
///   Simple Statistics with calm empty/sparse states, Custom-Unit Savings Calculator)
/// - Sub-tab 1: Risk Radar (embeds existing v2.5.0 PatternsScreen untouched)
class V3ProgressScreen extends ConsumerStatefulWidget {
  const V3ProgressScreen({super.key});

  @override
  ConsumerState<V3ProgressScreen> createState() => _V3ProgressScreenState();
}

class _V3ProgressScreenState extends ConsumerState<V3ProgressScreen> {
  int _subTab = 0; // 0 = Insights, 1 = Risk Radar
  late DateTime _visibleMonth;
  final TextEditingController _unitCtrl = TextEditingController();
  final TextEditingController _rateCtrl = TextEditingController();
  bool _savingsInitialized = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month, 1);
  }

  @override
  void dispose() {
    _unitCtrl.dispose();
    _rateCtrl.dispose();
    super.dispose();
  }

  void _syncSavingsControllers(V3RecoveryState rec) {
    if (_savingsInitialized) return;
    _savingsInitialized = true;
    _unitCtrl.text = rec.savingsUnitLabel;
    _rateCtrl.text = rec.savingsDailyRate > 0 ? rec.savingsDailyRate.toString() : '';
  }

  Future<void> _openEditDaySheet(
    BuildContext context,
    String dateKey,
    CalendarDayStatus currentStatus,
  ) async {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final recCtrl = ref.read(v3RecoveryControllerProvider.notifier);

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: ec.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        key: const Key('dot_calendar_edit_sheet'),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.dotCalendarEditDayTitle(dateKey),
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary),
                  ),
                ),
                IconButton(
                  icon: EndriamIcon(LucideGlyph.xClose, size: 18, color: ec.textMuted),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  key: const Key('btn_cal_set_clean'),
                  onPressed: () async {
                    await recCtrl.saveEveningReview(
                      dateKey: dateKey,
                      outcome: ReviewOutcome.clean,
                      difficulty: ReviewDifficulty.easy,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: Text(l10n.dotCalendarLegendClean),
                ),
                OutlinedButton(
                  key: const Key('btn_cal_set_lapse'),
                  onPressed: () async {
                    await recCtrl.saveEveningReview(
                      dateKey: dateKey,
                      outcome: ReviewOutcome.lapse,
                      difficulty: ReviewDifficulty.hard,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: Text(l10n.dotCalendarLegendLapse),
                ),
                OutlinedButton(
                  key: const Key('btn_cal_set_reset'),
                  onPressed: () async {
                    await recCtrl.saveEveningReview(
                      dateKey: dateKey,
                      outcome: ReviewOutcome.reset,
                      difficulty: ReviewDifficulty.hard,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: Text(l10n.dotCalendarLegendReset),
                ),
                if (currentStatus != CalendarDayStatus.none)
                  TextButton(
                    key: const Key('btn_cal_clear'),
                    onPressed: () async {
                      await recCtrl.clearCalendarDay(dateKey);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: Text(l10n.dotCalendarClearDay),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final rec = ref.watch(v3RecoveryControllerProvider);
    final todayKey = ref.read(v3RecoveryControllerProvider.notifier).todayKey;
    _syncSavingsControllers(rec);

    final dayStatusMap = InsightsCalculator.buildDayStatusMap(reviews: rec.reviews);
    final stats = InsightsCalculator.computeStats(
      dayStatusMap: dayStatusMap,
      urgeLogs: rec.urgeLogs,
      todayKey: todayKey,
    );

    final savings = SavingsCalculator.calculate(
      elapsed: Duration(days: stats.cleanDays),
      dailyRate: rec.savingsDailyRate,
      unitLabel: rec.savingsUnitLabel,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: _SubTabButton(
                  key: const Key('progress_tab_insights'),
                  label: l10n.progressSubTabInsights,
                  active: _subTab == 0,
                  onTap: () => setState(() => _subTab = 0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SubTabButton(
                  key: const Key('progress_tab_radar'),
                  label: l10n.progressSubTabRiskRadar,
                  active: _subTab == 1,
                  onTap: () => setState(() => _subTab = 1),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _subTab == 1
              ? const PatternsScreen()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    // 1. Friendly Empty State OR Summary Cards
                    if (stats.isEmpty)
                      Container(
                        key: const Key('insights_empty_card'),
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: ec.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: ec.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.insightsEmptyTitle,
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.insightsEmptyBody,
                              style: TextStyle(fontSize: 12.5, height: 1.45, color: ec.textMuted),
                            ),
                          ],
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: _MetricCard(
                                key: const Key('card_clean_streak'),
                                label: l10n.insightsCurrentStreakLabel,
                                value: l10n.insightsDaysUnit(stats.currentCleanStreak),
                                sub: '${l10n.insightsBestStreakLabel}: ${l10n.insightsDaysUnit(stats.bestCleanStreak)}',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _MetricCard(
                                key: const Key('card_clean_ratio'),
                                label: l10n.insightsCleanRatio30dLabel,
                                value: stats.trackedDays30d == 0
                                    ? l10n.insightsNoDataYet
                                    : '${(stats.cleanRatio30d * 100).round()}%',
                                sub: '${stats.cleanDays} ${l10n.dotCalendarLegendClean.toLowerCase()}',
                              ),
                            ),
                          ],
                        ),
                      ),

                    // 2. Monthly Dot Calendar (Tap-to-Edit)
                    _DotCalendarCard(
                      visibleMonth: _visibleMonth,
                      todayKey: todayKey,
                      dayStatusMap: dayStatusMap,
                      onPrevMonth: () => setState(
                        () => _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1, 1),
                      ),
                      onNextMonth: () => setState(
                        () => _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 1),
                      ),
                      onTapDay: (dateKey, st) => _openEditDaySheet(context, dateKey, st),
                    ),
                    const SizedBox(height: 12),

                    // 3. Simple Statistics
                    Container(
                      key: const Key('simple_stats_card'),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: ec.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: ec.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.simpleStatsTitle,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary),
                          ),
                          const SizedBox(height: 10),
                          if (stats.isSparse)
                            Text(
                              l10n.simpleStatsSparseNote,
                              key: const Key('simple_stats_sparse_note'),
                              style: TextStyle(fontSize: 12.5, height: 1.45, color: ec.textMuted),
                            )
                          else ...[
                            _StatRow(label: l10n.simpleStatsCleanDays, value: '${stats.cleanDays}'),
                            _StatRow(label: l10n.simpleStatsLapseDays, value: '${stats.lapseDays}'),
                            _StatRow(label: l10n.simpleStatsResetDays, value: '${stats.resetDays}'),
                            _StatRow(label: l10n.simpleStatsUrgesLogged, value: '${stats.totalUrgesLogged}'),
                            _StatRow(label: l10n.simpleStatsBreathingDone, value: '${stats.urgesWithBreathing}'),
                            if (stats.peakUrgeHour != null)
                              _StatRow(
                                label: l10n.simpleStatsPeakHour,
                                value: '${stats.peakUrgeHour!.toString().padLeft(2, '0')}:00',
                              ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 4. Custom-Unit Savings Calculator
                    Container(
                      key: const Key('savings_calculator_card'),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: ec.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: ec.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.savingsTitle,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.savingsSubtitle,
                            style: TextStyle(fontSize: 12, color: ec.textMuted),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  key: const Key('field_savings_unit'),
                                  controller: _unitCtrl,
                                  decoration: InputDecoration(
                                    labelText: l10n.savingsUnitLabel,
                                    hintText: l10n.savingsUnitHint,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  key: const Key('field_savings_rate'),
                                  controller: _rateCtrl,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  decoration: InputDecoration(
                                    labelText: l10n.savingsDailyRateLabel,
                                    hintText: l10n.savingsDailyRateHint,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              key: const Key('btn_save_savings'),
                              onPressed: () async {
                                final parsed = double.tryParse(_rateCtrl.text.trim()) ?? 0.0;
                                await ref.read(v3RecoveryControllerProvider.notifier).updateSavingsConfig(
                                      unitLabel: _unitCtrl.text,
                                      dailyRate: parsed,
                                    );
                              },
                              child: Text(l10n.savingsSaveConfig),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (rec.savingsDailyRate <= 0)
                            Text(
                              l10n.savingsEmptyHint,
                              style: TextStyle(fontSize: 12, color: ec.textMuted),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniSavingsStat(
                                    key: const Key('savings_total_value'),
                                    label: l10n.savingsTotalSaved,
                                    value: savings.formatAmount(savings.totalSaved),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _MiniSavingsStat(
                                    label: l10n.savingsMonthlyProjection,
                                    value: savings.formatAmount(savings.monthlyProjected),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _MiniSavingsStat(
                                    label: l10n.savingsYearlyProjection,
                                    value: savings.formatAmount(savings.yearlyProjected),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _DotCalendarCard extends StatelessWidget {
  final DateTime visibleMonth;
  final String todayKey;
  final Map<String, CalendarDayStatus> dayStatusMap;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final void Function(String dateKey, CalendarDayStatus status) onTapDay;

  const _DotCalendarCard({
    required this.visibleMonth,
    required this.todayKey,
    required this.dayStatusMap,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.onTapDay,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final monthLabel = DateFormat('MMMM yyyy').format(visibleMonth);
    final daysInMonth = DateUtils.getDaysInMonth(visibleMonth.year, visibleMonth.month);
    final firstWeekday = DateTime(visibleMonth.year, visibleMonth.month, 1).weekday; // 1=Mon..7=Sun
    final leadingBlanks = firstWeekday - 1;

    Color dotColor(CalendarDayStatus status) => switch (status) {
          CalendarDayStatus.clean => ec.accent,
          CalendarDayStatus.lapse => const Color(0xFFF59E0B),
          CalendarDayStatus.reset => ec.textMuted,
          CalendarDayStatus.none => Colors.transparent,
        };

    return Container(
      key: const Key('dot_calendar_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ec.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.dotCalendarTitle,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.dotCalendarSubtitle,
            style: TextStyle(fontSize: 11.5, color: ec.textMuted),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: ec.surfaceSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: ec.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  key: const Key('btn_cal_prev_month'),
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  onPressed: onPrevMonth,
                  icon: EndriamIcon(LucideGlyph.chevronLeft, size: 18, color: ec.textPrimary),
                ),
                Text(
                  monthLabel,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: ec.textPrimary),
                ),
                IconButton(
                  key: const Key('btn_cal_next_month'),
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  onPressed: onNextMonth,
                  icon: EndriamIcon(LucideGlyph.chevronRight, size: 18, color: ec.textPrimary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: ec.textMuted),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leadingBlanks + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (ctx, index) {
              if (index < leadingBlanks) return const SizedBox.shrink();
              final day = index - leadingBlanks + 1;
              final date = DateTime(visibleMonth.year, visibleMonth.month, day);
              final key = CalendarDateKey.fromDate(date);
              final status = dayStatusMap[key] ?? CalendarDayStatus.none;
              final isToday = key == todayKey;

              return Material(
                color: isToday ? ec.accentSoft : ec.surfaceSoft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: isToday ? ec.accent : ec.border),
                ),
                child: InkWell(
                  key: Key('cal_day_$key'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onTapDay(key, status),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$day',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                          color: ec.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: dotColor(status),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _LegendDot(color: ec.accent, label: l10n.dotCalendarLegendClean),
              _LegendDot(color: const Color(0xFFF59E0B), label: l10n.dotCalendarLegendLapse),
              _LegendDot(color: ec.textMuted, label: l10n.dotCalendarLegendReset),
            ],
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
        Text(label, style: TextStyle(fontSize: 11.5, color: ec.textMuted)),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  const _MetricCard({super.key, required this.label, required this.value, required this.sub});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ec.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: ec.textMuted)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: ec.accent),
          ),
          const SizedBox(height: 2),
          Text(sub, style: TextStyle(fontSize: 11, color: ec.textMuted)),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  const _StatRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(fontSize: 13, color: ec.textMuted))),
          Text(value, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: ec.textPrimary)),
        ],
      ),
    );
  }
}

class _MiniSavingsStat extends StatelessWidget {
  final String label;
  final String value;
  const _MiniSavingsStat({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ec.surfaceSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ec.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 10.5, color: ec.textMuted)),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: ec.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _SubTabButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SubTabButton({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Material(
      color: active ? ec.accentSoft : ec.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: active ? ec.accent : ec.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: active ? ec.accent : ec.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
