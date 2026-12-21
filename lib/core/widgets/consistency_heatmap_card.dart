import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../theme/endriam_theme.dart';
import '../../data/models/models.dart';
import '../../domain/calculators/insights_calculator.dart';
import '../../state/app_providers.dart';
import '../../state/v3_task_controller.dart';

/// 4-Week Consistency Heatmap driven by live v3 Today inputs (Habits, Dailies, To-Dos).
/// Respects `settings.heatmapStyle` (Grid, Dot Matrix, Intensity Bars, Thermal Warm)
/// controlled in Settings and updates immediately on selection.
class ConsistencyHeatmapCard extends ConsumerStatefulWidget {
  final bool expandToFill;

  const ConsistencyHeatmapCard({
    super.key,
    this.expandToFill = false,
  });

  @override
  ConsumerState<ConsistencyHeatmapCard> createState() => _ConsistencyHeatmapCardState();
}

class _ConsistencyHeatmapCardState extends ConsumerState<ConsistencyHeatmapCard> {
  int _selectedHeatDay = 27; // 0..27 (27 = Today)

  String _styleBadgeLabel(HeatmapStyle style) {
    switch (style) {
      case HeatmapStyle.grid:
        return 'Grid';
      case HeatmapStyle.dotMatrix:
        return 'Dot Matrix';
      case HeatmapStyle.intensityBars:
        return 'Bars';
      case HeatmapStyle.thermalWarm:
        return 'Thermal';
    }
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final settings = ref.watch(settingsProvider);
    final taskState = ref.watch(v3TaskControllerProvider);

    final v3Ratios = InsightsCalculator.buildHeatmapRatios(
      completions: taskState.completions,
      tasks: taskState.tasks,
      coinLedger: taskState.coinLedger,
    );

    final now = DateTime.now();
    final dayLevels = List<int>.generate(28, (idx) {
      final d = now.subtract(Duration(days: 27 - idx));
      final key = DateFormat('yyyy-MM-dd').format(d);
      final ratio = v3Ratios[key] ?? 0.0;
      if (ratio <= 0) return 0;
      if (ratio < 0.40) return 1;
      if (ratio < 0.75) return 2;
      if (ratio < 1.0) return 3;
      return 4;
    });
    const lvlPcts = [0, 33, 66, 85, 100];
    final avgPct = (dayLevels.fold<int>(0, (a, b) => a + lvlPcts[b]) / 28).round();
    final selDayLabel = _selectedHeatDay == 27 ? 'Today' : '${27 - _selectedHeatDay}d ago';
    final selDayPct = lvlPcts[dayLevels[_selectedHeatDay]];

    Widget buildGrid() {
      return RepaintBoundary(
        child: Column(
          children: List.generate(4, (row) {
            final rowWidget = Row(
              children: List.generate(7, (col) {
                final idx = row * 7 + col;
                final cell = _buildHeatmapCell(
                  ec: ec,
                  style: settings.heatmapStyle,
                  lvl: dayLevels[idx],
                  idx: idx,
                  selected: idx == _selectedHeatDay,
                  onTap: () => setState(() => _selectedHeatDay = idx),
                );
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: col < 6 ? 6 : 0),
                    child: widget.expandToFill
                        ? SizedBox.expand(child: cell)
                        : AspectRatio(aspectRatio: 1.15, child: cell),
                  ),
                );
              }),
            );
            if (widget.expandToFill) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: row < 3 ? 6 : 0),
                  child: rowWidget,
                ),
              );
            }
            return Padding(
              padding: EdgeInsets.only(bottom: row < 3 ? 6 : 0),
              child: rowWidget,
            );
          }),
        ),
      );
    }

    return Container(
      key: const Key('consistency_heatmap_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ec.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '4-Week Consistency',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: ec.textPrimary),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: ec.accentSoft, borderRadius: BorderRadius.circular(6)),
                          child: Text('$avgPct% Avg',
                              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: ec.accent)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$selDayLabel: $selDayPct% pace (tap any day)',
                      key: const Key('heatmap_selected_readout'),
                      style: TextStyle(fontSize: 10.5, color: ec.textMuted),
                    ),
                  ],
                ),
              ),
              Container(
                key: const Key('heatmap_style_badge'),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: ec.surfaceSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ec.border),
                ),
                child: Text(
                  _styleBadgeLabel(settings.heatmapStyle),
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: ec.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                Expanded(
                  child: Center(
                    child: Text(d,
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: ec.textMuted)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (widget.expandToFill) Expanded(child: buildGrid()) else buildGrid(),
        ],
      ),
    );
  }

  Widget _buildHeatmapCell({
    required EndriamColors ec,
    required HeatmapStyle style,
    required int lvl,
    required int idx,
    required bool selected,
    required VoidCallback onTap,
  }) {
    const alphas = [0.12, 0.30, 0.55, 0.78, 1.0];
    const thermalCols = [
      Color(0x18FFFFFF),
      Color(0xFF78350F),
      Color(0xFFB45309),
      Color(0xFFF59E0B),
      Color(0xFFFB7185),
    ];
    final border = selected ? Border.all(color: ec.textPrimary, width: 1.8) : Border.all(color: ec.border);

    Widget inner;
    switch (style) {
      case HeatmapStyle.dotMatrix:
        final sz = [8.0, 12.0, 16.0, 20.0, 22.0][lvl];
        inner = Center(
          child: Container(
            key: Key('heat_dot_$idx'),
            width: sz,
            height: sz,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ec.accent.withValues(alpha: alphas[lvl]),
            ),
          ),
        );
        break;
      case HeatmapStyle.intensityBars:
        final frac = [0.16, 0.36, 0.58, 0.80, 1.0][lvl];
        inner = Align(
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            heightFactor: frac,
            widthFactor: 0.82,
            child: Container(
              key: Key('heat_bar_$idx'),
              margin: const EdgeInsets.only(bottom: 2),
              decoration: BoxDecoration(
                color: ec.accent.withValues(alpha: alphas[lvl]),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        );
        break;
      case HeatmapStyle.thermalWarm:
        inner = Container(
          key: Key('heat_thermal_$idx'),
          decoration: BoxDecoration(
            color: thermalCols[lvl],
            borderRadius: BorderRadius.circular(7),
          ),
        );
        break;
      case HeatmapStyle.grid:
        final isToday = idx == 27;
        inner = Container(
          key: Key('heat_grid_$idx'),
          decoration: BoxDecoration(
            color: lvl == 0 ? ec.surfaceSoft : ec.accent.withValues(alpha: alphas[lvl]),
            borderRadius: BorderRadius.circular(7),
          ),
          alignment: Alignment.center,
          child: isToday
              ? Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: ec.warn),
                )
              : Text(
                  '${idx + 1}',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: lvl >= 3 ? ec.bg : ec.textMuted.withValues(alpha: lvl == 0 ? 0.55 : 0.9),
                  ),
                ),
        );
        break;
    }

    return InkWell(
      key: Key('heat_day_$idx'),
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: style == HeatmapStyle.intensityBars ? ec.surfaceSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: border,
        ),
        child: inner,
      ),
    );
  }
}
