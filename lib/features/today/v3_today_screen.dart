import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../core/widgets/endriam_snackbar.dart';
import '../../domain/calculators/savings_calculator.dart';
import '../../domain/calculators/streak_calculator.dart';
import '../../domain/entities/v3_entities.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/v3_recovery_controller.dart';
import '../../state/v3_task_controller.dart';

class V3TodayScreen extends ConsumerStatefulWidget {
  const V3TodayScreen({super.key});

  @override
  ConsumerState<V3TodayScreen> createState() => _V3TodayScreenState();
}

class _V3TodayScreenState extends ConsumerState<V3TodayScreen> {
  TaskType _activeTab = TaskType.habit;

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final taskState = ref.watch(v3TaskControllerProvider);
    final controller = ref.read(v3TaskControllerProvider.notifier);
    final todayKey = controller.todayKey;
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    final habits = taskState.habits;
    final dailies = taskState.dailiesDueOn(todayKey);
    final todos = taskState.todos;
    final recoveryEnabled = ref.watch(v3RecoveryControllerProvider.select((s) => s.recoveryEnabled));
    final quitTimers = recoveryEnabled ? taskState.quitTimers : const <EndriamTask>[];
    final completedDailies = dailies.where((d) => taskState.isDailyCompletedOn(d.id, todayKey)).length;

    if (!recoveryEnabled && _activeTab == TaskType.quitTimer) {
      _activeTab = TaskType.habit;
    }

    final tabs = <(TaskType, String, int)>[
      (TaskType.habit, l10n.sectionHabits, habits.length),
      (TaskType.daily, l10n.sectionDailies, dailies.length),
      (TaskType.todo, l10n.sectionTodos, todos.length),
      if (recoveryEnabled) (TaskType.quitTimer, l10n.sectionQuitTimers, quitTimers.length),
    ];

    Widget buildCurrentTabContent() {
      switch (_activeTab) {
        case TaskType.habit:
          if (habits.isEmpty) {
            return _TodayEmptyCard(
              title: l10n.todayEmptyTitle,
              body: l10n.todayEmptyBody,
              ctaLabel: l10n.actionAddTask,
              onAdd: () => showV3TaskEditorSheet(context, ref, initialType: TaskType.habit),
            );
          }
          return Column(
            children: [
              for (final h in habits)
                _HabitCard(
                  task: h,
                  positiveCount: taskState.habitTapsOn(h.id, todayKey, positive: true),
                  negativeCount: taskState.habitTapsOn(h.id, todayKey, positive: false),
                  onPositive: () async {
                    final delta = await controller.tapHabit(h.id, positive: true);
                    if (delta > 0 && context.mounted) {
                      showEndriamSnackBar(context, l10n.coinsEarned(delta), isWarning: false);
                    }
                  },
                  onNegative: () async {
                    final delta = await controller.tapHabit(h.id, positive: false);
                    if (delta < 0 && context.mounted) {
                      showEndriamSnackBar(context, '$delta ${l10n.coinsLabel}', isWarning: true);
                    }
                  },
                  onEdit: () => showV3TaskEditorSheet(context, ref, existing: h),
                ),
            ],
          );
        case TaskType.daily:
          if (dailies.isEmpty) {
            return _TodayEmptyCard(
              title: l10n.sectionDailies,
              body: l10n.sectionEmptyHint,
              ctaLabel: l10n.actionAddTask,
              onAdd: () => showV3TaskEditorSheet(context, ref, initialType: TaskType.daily),
            );
          }
          return Column(
            children: [
              for (final d in dailies)
                _DailyCard(
                  task: d,
                  completed: taskState.isDailyCompletedOn(d.id, todayKey),
                  streakDays: taskState.streakForDaily(d, todayKey).currentStreak,
                  scheduleSummary: _formatSchedule(l10n, d.schedule),
                  onToggle: () async {
                    final delta = await controller.toggleDailyToday(d.id);
                    if (!context.mounted) return;
                    if (delta > 0) {
                      showEndriamSnackBar(context, l10n.coinsEarned(delta), isWarning: false);
                    } else if (delta < 0) {
                      showEndriamSnackBar(context, '$delta ${l10n.coinsLabel}', isWarning: true);
                    }
                  },
                  onEdit: () => showV3TaskEditorSheet(context, ref, existing: d),
                ),
            ],
          );
        case TaskType.todo:
          if (todos.isEmpty) {
            return _TodayEmptyCard(
              title: l10n.sectionTodos,
              body: l10n.sectionEmptyHint,
              ctaLabel: l10n.actionAddTask,
              onAdd: () => showV3TaskEditorSheet(context, ref, initialType: TaskType.todo),
            );
          }
          return Column(
            children: [
              for (final todo in todos)
                _TodoCard(
                  task: todo,
                  onToggle: () async {
                    final delta = await controller.toggleTodo(todo.id);
                    if (!context.mounted) return;
                    if (delta > 0) {
                      showEndriamSnackBar(context, l10n.coinsEarned(delta), isWarning: false);
                    } else if (delta < 0) {
                      showEndriamSnackBar(context, '$delta ${l10n.coinsLabel}', isWarning: true);
                    }
                  },
                  onToggleChecklist: (itemId) => controller.toggleChecklistItem(todo.id, itemId),
                  onEdit: () => showV3TaskEditorSheet(context, ref, existing: todo),
                ),
            ],
          );
        case TaskType.quitTimer:
          if (quitTimers.isEmpty) {
            return _TodayEmptyCard(
              title: l10n.sectionQuitTimers,
              body: l10n.sectionEmptyHint,
              ctaLabel: l10n.actionAddTask,
              onAdd: () => showV3TaskEditorSheet(context, ref, initialType: TaskType.quitTimer),
            );
          }
          return Column(
            children: [
              for (final qt in quitTimers)
                _QuitTimerCard(
                  task: qt,
                  summary: taskState.quitSummaryFor(qt, nowMs),
                  onLogEvent: () => _showQuitEventDialog(context, ref, qt),
                  onEdit: () => showV3TaskEditorSheet(context, ref, existing: qt),
                ),
            ],
          );
      }
    }

    return Scaffold(
      backgroundColor: ec.bg,
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('btn_add_v3_task'),
        backgroundColor: ec.accent,
        foregroundColor: ec.bg,
        onPressed: () => showV3TaskEditorSheet(context, ref, initialType: _activeTab),
        icon: EndriamIcon(LucideGlyph.plus, size: 18, color: ec.bg),
        label: Text(
          l10n.actionAddTask,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _PillChip(
                      key: const Key('today_coins_chip'),
                      label: '${l10n.coinsLabel}: ${taskState.coinBalance}',
                      highlighted: true,
                    ),
                    _PillChip(
                      key: const Key('today_dailies_chip'),
                      label: l10n.todayDailiesSummary(completedDailies, dailies.length),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: ec.surface,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: ec.border),
                  ),
                  child: Row(
                    children: [
                      for (final t in tabs)
                        Expanded(
                          child: InkWell(
                            key: Key('today_tab_${t.$1.name}'),
                            borderRadius: BorderRadius.circular(9),
                            onTap: () => setState(() => _activeTab = t.$1),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                              decoration: BoxDecoration(
                                color: _activeTab == t.$1 ? ec.accentSoft : Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${t.$2} (${t.$3})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: _activeTab == t.$1 ? FontWeight.w800 : FontWeight.w600,
                                  color: _activeTab == t.$1 ? ec.accent : ec.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (taskState.allTags.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _TagChip(
                          label: l10n.filterAllTags,
                          selected: taskState.selectedTag == null,
                          onTap: () => controller.setSelectedTag(null),
                        ),
                        for (final tag in taskState.allTags) ...[
                          const SizedBox(width: 8),
                          _TagChip(
                            label: '#$tag',
                            selected: taskState.selectedTag == tag,
                            onTap: () => controller.setSelectedTag(
                              taskState.selectedTag == tag ? null : tag,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
              children: [
                buildCurrentTabContent(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatSchedule(AppLocalizations l10n, DailySchedule s) {
    switch (s.type) {
      case ScheduleType.daily:
        return l10n.scheduleDaily;
      case ScheduleType.weekdays:
        const names = {1: 'Mon', 2: 'Tue', 3: 'Wed', 4: 'Thu', 5: 'Fri', 6: 'Sat', 7: 'Sun'};
        final sorted = s.weekdays.toList()..sort();
        return sorted.map((d) => names[d] ?? '').join(', ');
      case ScheduleType.everyNDays:
        return l10n.scheduleEveryNDaysSummary(s.intervalDays);
    }
  }

  Future<void> _showQuitEventDialog(BuildContext context, WidgetRef ref, EndriamTask task) async {
    final l10n = AppLocalizations.of(context);
    final ec = context.ec;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: ec.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                task.title,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ec.textPrimary),
              ),
              const SizedBox(height: 14),
              ListTile(
                key: const Key('btn_minor_lapse'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  l10n.minorLapseTitle,
                  style: TextStyle(fontWeight: FontWeight.w700, color: ec.textPrimary),
                ),
                subtitle: Text(l10n.minorLapseBody, style: TextStyle(fontSize: 12, color: ec.textMuted)),
                onTap: () async {
                  await ref.read(v3TaskControllerProvider.notifier).logQuitEvent(
                        task.id,
                        fullReset: false,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
              ),
              Divider(color: ec.border),
              ListTile(
                key: const Key('btn_full_reset'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  l10n.fullResetTitle,
                  style: TextStyle(fontWeight: FontWeight.w700, color: ec.textPrimary),
                ),
                subtitle: Text(l10n.fullResetBody, style: TextStyle(fontSize: 12, color: ec.textMuted)),
                onTap: () async {
                  await ref.read(v3TaskControllerProvider.notifier).logQuitEvent(
                        task.id,
                        fullReset: true,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillChip extends StatelessWidget {
  final String label;
  final bool highlighted;
  const _PillChip({super.key, required this.label, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted ? ec.accentSoft : ec.surfaceSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: highlighted ? ec.accent : ec.border),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: highlighted ? ec.accent : ec.textPrimary,
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TagChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? ec.accentSoft : ec.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? ec.accent : ec.border),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? ec.accent : ec.textMuted,
          ),
        ),
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  final EndriamTask task;
  final int positiveCount;
  final int negativeCount;
  final VoidCallback onPositive;
  final VoidCallback onNegative;
  final VoidCallback onEdit;

  const _HabitCard({
    required this.task,
    required this.positiveCount,
    required this.negativeCount,
    required this.onPositive,
    required this.onNegative,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final showPlus = task.polarity == HabitPolarity.positive || task.polarity == HabitPolarity.both;
    final showMinus = task.polarity == HabitPolarity.negative || task.polarity == HabitPolarity.both;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ec.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onEdit,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ec.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '+$positiveCount / -$negativeCount${task.tags.isEmpty ? '' : '  •  ${task.tags.map((t) => '#$t').join(' ')}'}',
                    style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                  ),
                ],
              ),
            ),
          ),
          if (showMinus) ...[
            const SizedBox(width: 8),
            _ActionSquare(
              key: Key('habit_minus_${task.id}'),
              label: '-',
              color: ec.textMuted,
              onTap: onNegative,
            ),
          ],
          if (showPlus) ...[
            const SizedBox(width: 8),
            _ActionSquare(
              key: Key('habit_plus_${task.id}'),
              label: '+',
              color: ec.accent,
              onTap: onPositive,
            ),
          ],
        ],
      ),
    );
  }
}

class _ActionSquare extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionSquare({super.key, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: ec.surfaceSoft,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: ec.border),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color),
        ),
      ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  final EndriamTask task;
  final bool completed;
  final int streakDays;
  final String scheduleSummary;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  const _DailyCard({
    required this.task,
    required this.completed,
    required this.streakDays,
    required this.scheduleSummary,
    required this.onToggle,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: completed ? ec.accent : ec.border),
      ),
      child: Row(
        children: [
          InkWell(
            key: Key('daily_check_${task.id}'),
            borderRadius: BorderRadius.circular(8),
            onTap: onToggle,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: completed ? ec.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: completed ? ec.accent : ec.border, width: 1.6),
              ),
              alignment: Alignment.center,
              child: completed ? EndriamIcon(LucideGlyph.check, size: 15, color: ec.bg) : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: onEdit,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      decoration: completed ? TextDecoration.lineThrough : null,
                      color: completed ? ec.textMuted : ec.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$scheduleSummary  •  ${l10n.streakDays(streakDays)}${task.reminderTime != null ? '  •  ${task.reminderTime}' : ''}',
                    style: TextStyle(fontSize: 11.5, color: ec.textMuted),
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

class _TodoCard extends StatelessWidget {
  final EndriamTask task;
  final VoidCallback onToggle;
  final ValueChanged<String> onToggleChecklist;
  final VoidCallback onEdit;

  const _TodoCard({
    required this.task,
    required this.onToggle,
    required this.onToggleChecklist,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final doneSub = task.checklist.where((c) => c.done).length;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ec.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InkWell(
                key: Key('todo_check_${task.id}'),
                borderRadius: BorderRadius.circular(8),
                onTap: onToggle,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: task.done ? ec.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: task.done ? ec.accent : ec.border, width: 1.6),
                  ),
                  alignment: Alignment.center,
                  child: task.done ? EndriamIcon(LucideGlyph.check, size: 14, color: ec.bg) : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: onEdit,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          decoration: task.done ? TextDecoration.lineThrough : null,
                          color: task.done ? ec.textMuted : ec.textPrimary,
                        ),
                      ),
                      if (task.dueDateKey != null || task.checklist.isNotEmpty)
                        Text(
                          [
                            if (task.dueDateKey != null) task.dueDateKey!,
                            if (task.checklist.isNotEmpty) '$doneSub/${task.checklist.length}',
                          ].join('  •  '),
                          style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (task.checklist.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final item in task.checklist)
              InkWell(
                key: Key('todo_sub_${task.id}_${item.id}'),
                onTap: () => onToggleChecklist(item.id),
                child: Padding(
                  padding: const EdgeInsets.only(left: 34, top: 4, bottom: 4),
                  child: Row(
                    children: [
                      Icon(
                        item.done ? Icons.check_box : Icons.check_box_outline_blank,
                        size: 16,
                        color: item.done ? ec.accent : ec.textMuted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 12.5,
                            decoration: item.done ? TextDecoration.lineThrough : null,
                            color: item.done ? ec.textMuted : ec.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _QuitTimerCard extends StatelessWidget {
  final EndriamTask task;
  final QuitProgressSummary summary;
  final VoidCallback onLogEvent;
  final VoidCallback onEdit;

  const _QuitTimerCard({
    required this.task,
    required this.summary,
    required this.onLogEvent,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final d = summary.currentElapsed;
    final elapsedText = '${d.inDays}d ${d.inHours % 24}h ${d.inMinutes % 60}m';
    final savings = task.dailySavingsRate > 0
        ? SavingsCalculator.calculate(
            elapsed: d,
            dailyRate: task.dailySavingsRate,
            unitLabel: task.savingsUnitLabel,
          )
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ec.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onEdit,
                  child: Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: ec.textPrimary,
                    ),
                  ),
                ),
              ),
              TextButton(
                key: Key('quit_event_${task.id}'),
                onPressed: onLogEvent,
                child: Text(l10n.actionLogEvent, style: TextStyle(fontSize: 12, color: ec.accent)),
              ),
            ],
          ),
          Text(
            elapsedText,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: ec.accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            [
              l10n.lifetimeCleanDays(summary.lifetimeCleanDays),
              if (savings != null) savings.formatAmount(savings.totalSaved),
            ].join('  •  '),
            style: TextStyle(fontSize: 12, color: ec.textMuted),
          ),
        ],
      ),
    );
  }
}

/// Modal sheet to create or edit any of the 4 v3.0 task types.
Future<void> showV3TaskEditorSheet(
  BuildContext context,
  WidgetRef ref, {
  EndriamTask? existing,
  TaskType initialType = TaskType.daily,
}) async {
  final ec = context.ec;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ec.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _V3TaskEditorContent(
      existing: existing,
      initialType: existing?.type ?? initialType,
    ),
  );
}

class _V3TaskEditorContent extends ConsumerStatefulWidget {
  final EndriamTask? existing;
  final TaskType initialType;

  const _V3TaskEditorContent({required this.existing, required this.initialType});

  @override
  ConsumerState<_V3TaskEditorContent> createState() => _V3TaskEditorContentState();
}

class _V3TaskEditorContentState extends ConsumerState<_V3TaskEditorContent> {
  final _uuid = const Uuid();
  late TaskType _type;
  late TextEditingController _titleCtrl;
  late TextEditingController _notesCtrl;
  late TextEditingController _tagsCtrl;
  late TextEditingController _dueCtrl;
  late TextEditingController _intervalCtrl;
  late TextEditingController _checklistInputCtrl;
  late TextEditingController _savingsRateCtrl;
  late TextEditingController _savingsUnitCtrl;

  late HabitPolarity _polarity;
  late ScheduleType _scheduleType;
  late Set<int> _weekdays;
  late List<ChecklistItem> _checklist;
  String? _reminderTime;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? widget.initialType;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _tagsCtrl = TextEditingController(text: e?.tags.join(', ') ?? '');
    _dueCtrl = TextEditingController(text: e?.dueDateKey ?? '');
    _intervalCtrl = TextEditingController(text: '${e?.schedule.intervalDays ?? 2}');
    _checklistInputCtrl = TextEditingController();
    _savingsRateCtrl = TextEditingController(
      text: (e != null && e.dailySavingsRate > 0) ? '${e.dailySavingsRate}' : '',
    );
    _savingsUnitCtrl = TextEditingController(text: e?.savingsUnitLabel ?? '');
    _polarity = e?.polarity ?? HabitPolarity.positive;
    _scheduleType = e?.schedule.type ?? ScheduleType.daily;
    _weekdays = Set<int>.from(e?.schedule.weekdays ?? const {1, 2, 3, 4, 5, 6, 7});
    _checklist = List<ChecklistItem>.from(e?.checklist ?? const []);
    _reminderTime = e?.reminderTime;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    _tagsCtrl.dispose();
    _dueCtrl.dispose();
    _intervalCtrl.dispose();
    _checklistInputCtrl.dispose();
    _savingsRateCtrl.dispose();
    _savingsUnitCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickReminderTime() async {
    final initial = TimeOfDay.now();
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      final hh = picked.hour.toString().padLeft(2, '0');
      final mm = picked.minute.toString().padLeft(2, '0');
      setState(() => _reminderTime = '$hh:$mm');
    }
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;

    final tags = _tagsCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final controller = ref.read(v3TaskControllerProvider.notifier);
    DailySchedule schedule;
    if (_scheduleType == ScheduleType.weekdays) {
      schedule = DailySchedule.onWeekdays(_weekdays);
    } else if (_scheduleType == ScheduleType.everyNDays) {
      final n = int.tryParse(_intervalCtrl.text.trim()) ?? 2;
      schedule = DailySchedule.everyNDays(
        n,
        anchorDateKey: widget.existing?.schedule.anchorDateKey ?? controller.todayKey,
      );
    } else {
      schedule = const DailySchedule.everyDay();
    }

    await controller.saveTask(
      existingId: widget.existing?.id,
      type: _type,
      title: title,
      notes: _notesCtrl.text,
      tags: tags,
      polarity: _polarity,
      schedule: schedule,
      checklist: _checklist,
      dueDateKey: _dueCtrl.text,
      reminderTime: _reminderTime,
      dailySavingsRate: double.tryParse(_savingsRateCtrl.text.trim()) ?? 0.0,
      savingsUnitLabel: _savingsUnitCtrl.text,
    );

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  widget.existing == null ? l10n.actionAddTask : l10n.actionEditTask,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: ec.textPrimary),
                ),
                const Spacer(),
                if (widget.existing != null)
                  IconButton(
                    key: const Key('btn_delete_v3_task'),
                    icon: EndriamIcon(LucideGlyph.trash, size: 18, color: ec.textMuted),
                    onPressed: () async {
                      await ref.read(v3TaskControllerProvider.notifier).deleteTask(widget.existing!.id);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Task Type selector (disabled when editing existing)
            if (widget.existing == null) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in [
                    (TaskType.habit, l10n.sectionHabits),
                    (TaskType.daily, l10n.sectionDailies),
                    (TaskType.todo, l10n.sectionTodos),
                    (TaskType.quitTimer, l10n.sectionQuitTimers),
                  ])
                    ChoiceChip(
                      key: Key('type_chip_${entry.$1.name}'),
                      label: Text(entry.$2),
                      selected: _type == entry.$1,
                      onSelected: (_) => setState(() => _type = entry.$1),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            TextField(
              key: const Key('field_task_title'),
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: l10n.fieldTitleLabel,
                hintText: l10n.fieldTitleHint,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('field_task_tags'),
              controller: _tagsCtrl,
              decoration: InputDecoration(
                labelText: l10n.fieldTagsLabel,
                hintText: l10n.fieldTagsHint,
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _tagsCtrl,
              builder: (context, val, _) {
                final raw = val.text;
                if (raw.trim().isEmpty) return const SizedBox.shrink();
                final parts = raw.split(',');
                final completed = parts
                    .sublist(0, parts.length - 1)
                    .map((e) => e.trim().toLowerCase())
                    .where((e) => e.isNotEmpty)
                    .toSet()
                    .toList();
                final current = parts.last.trim().toLowerCase();
                if (completed.isEmpty && current.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    key: const Key('live_tag_highlights'),
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final tag in completed)
                        InputChip(
                          label: Text('#$tag', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: ec.accent)),
                          backgroundColor: ec.accentSoft,
                          side: BorderSide(color: ec.accent),
                          deleteIconColor: ec.accent,
                          visualDensity: VisualDensity.compact,
                          onDeleted: () {
                            final rem = completed.where((t) => t != tag).toList();
                            final nextStr = rem.isEmpty
                                ? current
                                : (current.isEmpty ? '${rem.join(', ')}, ' : '${rem.join(', ')}, $current');
                            _tagsCtrl.value = TextEditingValue(
                              text: nextStr,
                              selection: TextSelection.collapsed(offset: nextStr.length),
                            );
                          },
                        ),
                      if (current.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD97706).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xFFD97706)),
                          ),
                          child: Text(
                            '#$current...',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFD97706),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),

            if (_type == TaskType.habit) ...[
              const SizedBox(height: 12),
              Text(l10n.fieldPolarity, style: TextStyle(fontSize: 12.5, color: ec.textMuted)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.polarityPositive),
                    selected: _polarity == HabitPolarity.positive,
                    onSelected: (_) => setState(() => _polarity = HabitPolarity.positive),
                  ),
                  ChoiceChip(
                    label: Text(l10n.polarityNegative),
                    selected: _polarity == HabitPolarity.negative,
                    onSelected: (_) => setState(() => _polarity = HabitPolarity.negative),
                  ),
                  ChoiceChip(
                    label: Text(l10n.polarityBoth),
                    selected: _polarity == HabitPolarity.both,
                    onSelected: (_) => setState(() => _polarity = HabitPolarity.both),
                  ),
                ],
              ),
            ],

            if (_type == TaskType.daily) ...[
              const SizedBox(height: 12),
              Text(l10n.fieldSchedule, style: TextStyle(fontSize: 12.5, color: ec.textMuted)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.scheduleDaily),
                    selected: _scheduleType == ScheduleType.daily,
                    onSelected: (_) => setState(() => _scheduleType = ScheduleType.daily),
                  ),
                  ChoiceChip(
                    label: Text(l10n.scheduleWeekdays),
                    selected: _scheduleType == ScheduleType.weekdays,
                    onSelected: (_) => setState(() => _scheduleType = ScheduleType.weekdays),
                  ),
                  ChoiceChip(
                    label: Text(l10n.scheduleEveryNDays),
                    selected: _scheduleType == ScheduleType.everyNDays,
                    onSelected: (_) => setState(() => _scheduleType = ScheduleType.everyNDays),
                  ),
                ],
              ),
              if (_scheduleType == ScheduleType.weekdays) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final d in const [
                      (1, 'M'),
                      (2, 'T'),
                      (3, 'W'),
                      (4, 'T'),
                      (5, 'F'),
                      (6, 'S'),
                      (7, 'S'),
                    ])
                      FilterChip(
                        label: Text(d.$2),
                        selected: _weekdays.contains(d.$1),
                        onSelected: (sel) => setState(() {
                          if (sel) {
                            _weekdays.add(d.$1);
                          } else if (_weekdays.length > 1) {
                            _weekdays.remove(d.$1);
                          }
                        }),
                      ),
                  ],
                ),
              ],
              if (_scheduleType == ScheduleType.everyNDays) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _intervalCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.scheduleIntervalLabel),
                ),
              ],
            ],

            if (_type == TaskType.todo) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _dueCtrl,
                decoration: InputDecoration(labelText: l10n.fieldDueDate),
              ),
              const SizedBox(height: 10),
              Text(l10n.fieldChecklist, style: TextStyle(fontSize: 12.5, color: ec.textMuted)),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('field_checklist_add'),
                      controller: _checklistInputCtrl,
                      decoration: InputDecoration(hintText: l10n.fieldChecklistAddHint),
                    ),
                  ),
                  IconButton(
                    key: const Key('btn_checklist_add'),
                    icon: EndriamIcon(LucideGlyph.plus, size: 18, color: ec.accent),
                    onPressed: () {
                      final txt = _checklistInputCtrl.text.trim();
                      if (txt.isEmpty) return;
                      setState(() {
                        _checklist.add(ChecklistItem(id: _uuid.v4(), title: txt));
                        _checklistInputCtrl.clear();
                      });
                    },
                  ),
                ],
              ),
              for (final item in _checklist)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.title, style: TextStyle(fontSize: 13, color: ec.textPrimary)),
                  trailing: IconButton(
                    icon: EndriamIcon(LucideGlyph.xClose, size: 15, color: ec.textMuted),
                    onPressed: () => setState(() => _checklist.removeWhere((c) => c.id == item.id)),
                  ),
                ),
            ],

            if (_type == TaskType.quitTimer) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _savingsRateCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.fieldSavingsRate),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _savingsUnitCtrl,
                decoration: InputDecoration(labelText: l10n.fieldSavingsUnit),
              ),
            ],

            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.fieldReminder}: ${_reminderTime ?? l10n.reminderNone}',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ec.textPrimary),
                      ),
                      Text(
                        l10n.reminderDiscreetHint,
                        style: TextStyle(fontSize: 11, color: ec.textMuted),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _pickReminderTime,
                  child: Text(_reminderTime == null ? l10n.actionEdit : _reminderTime!),
                ),
                if (_reminderTime != null)
                  IconButton(
                    icon: EndriamIcon(LucideGlyph.xClose, size: 16, color: ec.textMuted),
                    onPressed: () => setState(() => _reminderTime = null),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('btn_save_v3_task'),
                onPressed: _save,
                child: Text(l10n.actionSave),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayEmptyCard extends StatelessWidget {
  final String title;
  final String body;
  final String ctaLabel;
  final VoidCallback onAdd;

  const _TodayEmptyCard({
    required this.title,
    required this.body,
    required this.ctaLabel,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Container(
      key: const Key('today_empty_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ec.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ec.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(body, style: TextStyle(fontSize: 13, color: ec.textMuted)),
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('btn_empty_quick_add'),
            style: FilledButton.styleFrom(backgroundColor: ec.accent, foregroundColor: ec.bg),
            onPressed: onAdd,
            icon: EndriamIcon(LucideGlyph.plus, size: 16, color: ec.bg),
            label: Text(ctaLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
