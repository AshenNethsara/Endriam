import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/gamification/level_engine.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../data/models/models.dart';
import '../../state/app_providers.dart';

class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  int _subtab = 0; // 0=Habits/Dailies, 1=Goals, 2=To-Dos
  final Map<String, TextEditingController> _msControllers = {};

  @override
  void dispose() {
    for (final c in _msControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _msCtrl(String goalId) =>
      _msControllers.putIfAbsent(goalId, () => TextEditingController());

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
  }

  void _showGoalEditorSheet({MilestoneGoal? existing}) {
    final ec = context.ec;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final currCtrl = TextEditingController(text: '${existing?.currentStep ?? 0}');
    final targCtrl = TextEditingController(text: '${existing?.targetStep ?? 30}');
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'days');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: ec.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(18, 16, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(existing == null ? 'Add Milestone Goal' : 'Edit Milestone Goal',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary)),
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Close', style: TextStyle(color: ec.textMuted))),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: titleCtrl,
              decoration: _inputDeco(ec, 'Goal Title (e.g., 30-Day Clean Evening Streak)'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: currCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _inputDeco(ec, 'Current'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: targCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _inputDeco(ec, 'Target'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: unitCtrl,
                    decoration: _inputDeco(ec, 'Unit'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  final title = titleCtrl.text.trim();
                  if (title.isEmpty) {
                    _toast('Enter a goal title');
                    return;
                  }
                  await ref.read(endriamProvider.notifier).saveGoal(
                        id: existing?.id,
                        title: title,
                        currentStep: int.tryParse(currCtrl.text) ?? 0,
                        targetStep: (int.tryParse(targCtrl.text) ?? 30).clamp(1, 99999),
                        unit: unitCtrl.text.trim().isEmpty ? 'days' : unitCtrl.text.trim(),
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                  _toast(existing == null ? 'Milestone Goal added!' : 'Goal updated!');
                },
                child: Text(existing == null ? 'Save Goal' : 'Update Goal'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTodoEditorSheet({QuickTodo? existing}) {
    final ec = context.ec;
    final ctrl = TextEditingController(text: existing?.title ?? '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: ec.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(18, 16, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(existing == null ? 'Add Quick To-Do' : 'Edit To-Do',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary)),
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Close', style: TextStyle(color: ec.textMuted))),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              decoration: _inputDeco(ec, 'e.g., Export monthly JSON backup'),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  if (ctrl.text.trim().isEmpty) {
                    _toast('Enter a task title');
                    return;
                  }
                  await ref.read(endriamProvider.notifier).saveTodo(id: existing?.id, title: ctrl.text.trim());
                  if (ctx.mounted) Navigator.pop(ctx);
                  _toast(existing == null ? 'Quick To-Do added!' : 'To-Do updated!');
                },
                child: Text(existing == null ? 'Save To-Do' : 'Update To-Do'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final settings = ref.watch(settingsProvider);
    final data = ref.watch(endriamProvider);

    final showTodos = settings.planStructure != PlanStructureMode.standard;
    final activeSub = (!showTodos && _subtab == 2) ? 0 : _subtab;
    final habitsLabel = settings.planStructure == PlanStructureMode.habitica ? 'Dailies' : 'Habits';
    final structureLabel = switch (settings.planStructure) {
      PlanStructureMode.standard => 'Habits | Goals',
      PlanStructureMode.withTodos => 'Habits | Goals | To-Dos',
      PlanStructureMode.habitica => 'Habitica 3-Type Mode',
    };
    final addLabel = activeSub == 0
        ? (settings.planStructure == PlanStructureMode.habitica ? '+ Daily' : '+ Habit')
        : activeSub == 1
            ? '+ Goal'
            : '+ To-Do';

    return ListView(
      key: const PageStorageKey('plan_list'),
      physics: const ClampingScrollPhysics(),
      cacheExtent: 600,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: [
        // Header Row: Structure Label + Reward Shop + Add Button
        Row(
          children: [
            Expanded(
              child: Text(structureLabel,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: ec.textMuted)),
            ),
            if (settings.shopMode != ShopMode.xpOnly) ...[
              InkWell(
                key: const Key('btn_plan_shop'),
                borderRadius: BorderRadius.circular(11),
                onTap: () => showRewardShopSheet(context, ref),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: ec.surfaceSoft,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: ec.border),
                  ),
                  alignment: Alignment.center,
                  child: EndriamIcon(LucideGlyph.storefront, size: 16, color: ec.warn),
                ),
              ),
              const SizedBox(width: 8),
            ],
            InkWell(
              key: const Key('btn_plan_add'),
              borderRadius: BorderRadius.circular(11),
              onTap: () {
                if (activeSub == 0) {
                  showHabitEditorSheet(context, ref);
                } else if (activeSub == 1) {
                  _showGoalEditorSheet();
                } else {
                  _showTodoEditorSheet();
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                decoration: BoxDecoration(
                  color: ec.accent,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  addLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Subtab Segmented Bar
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: ec.surfaceSoft,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: ec.border),
          ),
          child: Row(
            children: [
              _SubTabBtn(
                key: const Key('subtab_habits'),
                label: '$habitsLabel (${data.habits.length})',
                active: activeSub == 0,
                onTap: () => setState(() => _subtab = 0),
              ),
              _SubTabBtn(
                key: const Key('subtab_goals'),
                label: 'Goals (${data.goals.length})',
                active: activeSub == 1,
                onTap: () => setState(() => _subtab = 1),
              ),
              if (showTodos)
                _SubTabBtn(
                  key: const Key('subtab_todos'),
                  label: 'To-Dos (${data.todos.length})',
                  active: activeSub == 2,
                  onTap: () => setState(() => _subtab = 2),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // HABITS LIST
        if (activeSub == 0) ...[
          if (data.habits.isEmpty)
            _EmptyPlanCard('No habits yet. Tap $addLabel above to add one.')
          else
            ...data.habits.map((h) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ec.surface,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: ec.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(h.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: ec.textPrimary)),
                          ),
                          Text('+${h.baseXp} XP',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: ec.accent)),
                          const SizedBox(width: 8),
                          _SmallIconBtn(
                            glyph: LucideGlyph.editPencil,
                            color: ec.textMuted,
                            bg: ec.surfaceSoft,
                            onTap: () => showHabitEditorSheet(context, ref, existing: h),
                          ),
                          const SizedBox(width: 5),
                          _SmallIconBtn(
                            glyph: LucideGlyph.trash,
                            color: ec.redTask,
                            bg: ec.redTask.withValues(alpha: 0.14),
                            onTap: () async {
                              await ref.read(endriamProvider.notifier).deleteHabit(h.id);
                              _toast('Habit removed');
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        h.subtasks.isEmpty
                            ? h.scheduledTime
                            : '${h.scheduledTime} • ${h.subtasks.map((s) => s.text).join(', ')}',
                        style: TextStyle(fontSize: 11, color: ec.textMuted),
                      ),
                    ],
                  ),
                )),
        ]
        // GOALS LIST (WITH INTERACTIVE MILESTONES)
        else if (activeSub == 1) ...[
          if (data.goals.isEmpty)
            const _EmptyPlanCard('No milestone goals yet. Tap + Goal above.')
          else
            ...data.goals.map((g) {
              final pct = (g.progress * 100).round();
              final ctrl = _msCtrl(g.id);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ec.surface,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: ec.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(g.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: ec.textPrimary)),
                        ),
                        if (!g.hasMilestones)
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => ref.read(endriamProvider.notifier).incrementGoal(g.id),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: ec.accentSoft, borderRadius: BorderRadius.circular(8)),
                              child: Text('+1', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: ec.accent)),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: ec.accentSoft, borderRadius: BorderRadius.circular(99)),
                            child: Text('$pct%', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: ec.accent)),
                          ),
                        const SizedBox(width: 6),
                        _SmallIconBtn(
                          glyph: LucideGlyph.editPencil,
                          color: ec.textMuted,
                          bg: ec.surfaceSoft,
                          onTap: () => _showGoalEditorSheet(existing: g),
                        ),
                        const SizedBox(width: 5),
                        _SmallIconBtn(
                          glyph: LucideGlyph.trash,
                          color: ec.redTask,
                          bg: ec.redTask.withValues(alpha: 0.14),
                          onTap: () async {
                            await ref.read(endriamProvider.notifier).deleteGoal(g.id);
                            _toast('Goal removed');
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          g.hasMilestones
                              ? '${g.completedMilestones} of ${g.milestones.length} milestones'
                              : 'Progress',
                          style: TextStyle(fontSize: 11, color: ec.textMuted),
                        ),
                        Text(
                          g.hasMilestones ? '$pct%' : '${g.currentStep} / ${g.targetStep} ${g.unit}',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: ec.accent),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: g.progress,
                        minHeight: 6,
                        backgroundColor: ec.surfaceSoft,
                        valueColor: AlwaysStoppedAnimation(ec.accent),
                      ),
                    ),
                    if (g.hasMilestones) ...[
                      const SizedBox(height: 8),
                      for (var i = 0; i < g.milestones.length; i++)
                        Container(
                          margin: const EdgeInsets.only(bottom: 5),
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                          decoration: BoxDecoration(
                            color: ec.surfaceSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () => ref.read(endriamProvider.notifier).toggleGoalMilestone(g.id, i),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 18,
                                        height: 18,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: g.milestones[i].done ? ec.accent : Colors.transparent,
                                          border: Border.all(
                                            color: g.milestones[i].done ? ec.accent : ec.textMuted,
                                            width: 1.4,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          g.milestones[i].done ? '✓' : '${i + 1}',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                            color: g.milestones[i].done ? ec.bg : ec.textMuted,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          g.milestones[i].text,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: g.milestones[i].done ? ec.textMuted : ec.textPrimary,
                                            decoration: g.milestones[i].done ? TextDecoration.lineThrough : null,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () => ref.read(endriamProvider.notifier).deleteGoalMilestone(g.id, i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: EndriamIcon(LucideGlyph.xClose, size: 13, color: ec.textMuted),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: ctrl,
                            style: TextStyle(fontSize: 11.5, color: ec.textPrimary),
                            decoration: _inputDeco(ec, 'Break into milestone step...', dense: true),
                            onSubmitted: (val) async {
                              if (val.trim().isEmpty) return;
                              await ref.read(endriamProvider.notifier).addGoalMilestone(g.id, val);
                              ctrl.clear();
                              _toast('Milestone step added!');
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () async {
                            if (ctrl.text.trim().isEmpty) {
                              _toast('Enter a milestone step');
                              return;
                            }
                            await ref.read(endriamProvider.notifier).addGoalMilestone(g.id, ctrl.text);
                            ctrl.clear();
                            _toast('Milestone step added!');
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                            decoration: BoxDecoration(color: ec.accentSoft, borderRadius: BorderRadius.circular(10)),
                            child: Text('+ Step', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: ec.accent)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ]
        // TODOS LIST
        else ...[
          if (data.todos.isEmpty)
            const _EmptyPlanCard('No quick to-dos yet. Tap + To-Do above.')
          else
            ...data.todos.map((t) => Container(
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
                          onTap: () => ref.read(endriamProvider.notifier).toggleTodo(t.id),
                          child: Text(
                            t.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: t.done ? ec.textMuted : ec.textPrimary,
                              decoration: t.done ? TextDecoration.lineThrough : null,
                            ),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: ec.accentSoft, borderRadius: BorderRadius.circular(6)),
                        child: Text('+15', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: ec.accent)),
                      ),
                      const SizedBox(width: 6),
                      _SmallIconBtn(
                        glyph: LucideGlyph.editPencil,
                        color: ec.textMuted,
                        bg: ec.surfaceSoft,
                        onTap: () => _showTodoEditorSheet(existing: t),
                      ),
                      const SizedBox(width: 5),
                      _SmallIconBtn(
                        glyph: LucideGlyph.trash,
                        color: ec.redTask,
                        bg: ec.redTask.withValues(alpha: 0.14),
                        onTap: () async {
                          await ref.read(endriamProvider.notifier).deleteTodo(t.id);
                          _toast('To-Do removed');
                        },
                      ),
                    ],
                  ),
                )),
        ],
      ],
    );
  }
}

/// Habit Bottom Sheet with 4 XP Weight Pills (+10/+15/+20/+25) & Sub-Steps Chip Builder
void showHabitEditorSheet(BuildContext context, WidgetRef ref, {HabitItem? existing}) {
  final ec = context.ec;
  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final subCtrl = TextEditingController();
  var selectedTime = existing?.scheduledTime ?? '07:30';
  var selectedXp = existing?.baseXp ?? 15;
  final draftSubs = List<SubStepItem>.from(existing?.subtasks ?? const []);
  const xpOpts = [(10, 'Light'), (15, 'Std'), (20, 'Strong'), (25, 'Deep')];

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: ec.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        void pushSub() {
          final v = subCtrl.text.trim();
          if (v.isEmpty) return;
          for (final part in v.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty)) {
            draftSubs.add(SubStepItem(text: part));
          }
          subCtrl.clear();
          setModalState(() {});
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(18, 12, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ec.textMuted.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(existing == null ? 'New Habit' : 'Edit Habit',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary)),
                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Close', style: TextStyle(color: ec.textMuted))),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    flex: 8,
                    child: TextField(
                      controller: titleCtrl,
                      decoration: _inputDeco(ec, 'Habit Title (e.g., 20m Deep Study)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final parts = selectedTime.split(':');
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: TimeOfDay(
                            hour: int.tryParse(parts[0]) ?? 7,
                            minute: int.tryParse(parts.length > 1 ? parts[1] : '30') ?? 30,
                          ),
                        );
                        if (picked != null) {
                          selectedTime =
                              '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                          setModalState(() {});
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        decoration: BoxDecoration(
                          color: ec.bg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ec.border),
                        ),
                        alignment: Alignment.center,
                        child: Text(selectedTime,
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: ec.textPrimary)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text('XP Weight', style: TextStyle(fontSize: 11, color: ec.textMuted)),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (final opt in xpOpts) ...[
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(11),
                        onTap: () => setModalState(() => selectedXp = opt.$1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: selectedXp == opt.$1 ? ec.accent : ec.surfaceSoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Column(
                            children: [
                              Text('+${opt.$1}',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: selectedXp == opt.$1
                                          ? Theme.of(ctx).colorScheme.onPrimary
                                          : ec.textPrimary)),
                              Text(opt.$2,
                                  style: TextStyle(
                                      fontSize: 9.5,
                                      color: selectedXp == opt.$1
                                          ? Theme.of(ctx).colorScheme.onPrimary.withValues(alpha: 0.85)
                                          : ec.textMuted)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (opt != xpOpts.last) const SizedBox(width: 6),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Break into Sub-Steps (${draftSubs.length})',
                      style: TextStyle(fontSize: 11, color: ec.textMuted)),
                  Text('Optional', style: TextStyle(fontSize: 10, color: ec.textMuted)),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: subCtrl,
                      decoration: _inputDeco(ec, 'Add a small step...', dense: true),
                      onSubmitted: (_) => pushSub(),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: pushSub,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                      decoration: BoxDecoration(color: ec.accentSoft, borderRadius: BorderRadius.circular(10)),
                      child: Text('+ Step', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: ec.accent)),
                    ),
                  ),
                ],
              ),
              if (draftSubs.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < draftSubs.length; i++)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: ec.surfaceSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(draftSubs[i].text, style: TextStyle(fontSize: 11, color: ec.textPrimary)),
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: () => setModalState(() => draftSubs.removeAt(i)),
                              child: EndriamIcon(LucideGlyph.xClose, size: 12, color: ec.textMuted),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    if (subCtrl.text.trim().isNotEmpty) pushSub();
                    final title = titleCtrl.text.trim();
                    if (title.isEmpty) return;
                    await ref.read(endriamProvider.notifier).saveHabit(
                          id: existing?.id,
                          title: title,
                          scheduledTime: selectedTime,
                          baseXp: selectedXp,
                          subtasks: draftSubs,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: Text(existing == null ? 'Save Habit' : 'Update Habit'),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Custom Reward Shop Modal (with MintedCoinIcon, Add Reward, and Redeem tracking)
void showRewardShopSheet(BuildContext context, WidgetRef ref) {
  final ec = context.ec;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: ec.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) => Consumer(
      builder: (ctx, ref, _) {
        final data = ref.watch(endriamProvider);
        final coins = data.progress.coins;
        return Padding(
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
                      Text('Custom Reward Shop',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary)),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Text('Balance: ', style: TextStyle(fontSize: 11.5, color: ec.textMuted)),
                          const MintedCoinIcon(size: 15),
                          const SizedBox(width: 4),
                          Text('$coins', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: ec.warn)),
                        ],
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(9),
                        onTap: () => _showAddRewardDialog(ctx, ref),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(color: ec.accentSoft, borderRadius: BorderRadius.circular(9)),
                          child: Text('+ Reward', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: ec.accent)),
                        ),
                      ),
                      const SizedBox(width: 6),
                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Close', style: TextStyle(color: ec.textMuted))),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (data.shopItems.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text('Add your own real-life rewards to redeem with earned coins.',
                      style: TextStyle(fontSize: 12, color: ec.textMuted)),
                )
              else
                ...data.shopItems.map((item) {
                  final canAfford = coins >= item.coinCost;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: ec.surfaceSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.title,
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ec.textPrimary)),
                              Text('Redeemed ${item.redeemed}×', style: TextStyle(fontSize: 10.5, color: ec.textMuted)),
                            ],
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () async {
                            final ok = await ref.read(endriamProvider.notifier).redeemShopItem(item);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(SnackBar(
                                  content: Text(ok ? 'Redeemed: ${item.title}!' : 'Not enough Coins yet!'),
                                ));
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: canAfford ? ec.accent : ec.surface,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const MintedCoinIcon(size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  '${item.coinCost}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: canAfford
                                        ? Theme.of(ctx).colorScheme.onPrimary
                                        : ec.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    ),
  );
}

void _showAddRewardDialog(BuildContext context, WidgetRef ref) {
  final ec = context.ec;
  final titleCtrl = TextEditingController();
  final costCtrl = TextEditingController(text: '80');
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: ec.surface,
      title: Text('Add Custom Reward', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: titleCtrl, decoration: _inputDeco(ec, 'e.g., Buy a new book')),
          const SizedBox(height: 10),
          TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: _inputDeco(ec, 'Coin Cost')),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            if (titleCtrl.text.trim().isEmpty) return;
            await ref.read(endriamProvider.notifier).addShopItem(
                  titleCtrl.text.trim(),
                  int.tryParse(costCtrl.text) ?? 80,
                );
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('Save Reward'),
        ),
      ],
    ),
  );
}

InputDecoration _inputDeco(EndriamColors ec, String hint, {bool dense = false}) => InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: dense ? 11.5 : 12.5, color: ec.textMuted),
      filled: true,
      fillColor: ec.bg,
      isDense: dense,
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: dense ? 9 : 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: ec.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: ec.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: ec.accent)),
    );

class _SubTabBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _SubTabBtn({super.key, required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? ec.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: active ? Theme.of(context).colorScheme.onPrimary : ec.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _SmallIconBtn extends StatelessWidget {
  final LucideGlyph glyph;
  final Color color;
  final Color bg;
  final VoidCallback onTap;
  const _SmallIconBtn({required this.glyph, required this.color, required this.bg, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        alignment: Alignment.center,
        child: EndriamIcon(glyph, size: 13, color: color, strokeWidth: 2.0),
      ),
    );
  }
}

class _EmptyPlanCard extends StatelessWidget {
  final String text;
  const _EmptyPlanCard(this.text);

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: ec.border),
      ),
      alignment: Alignment.center,
      child: Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: ec.textMuted)),
    );
  }
}
