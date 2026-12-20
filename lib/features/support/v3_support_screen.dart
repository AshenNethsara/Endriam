import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../domain/entities/v3_entities.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/v3_recovery_controller.dart';
import '../focus/focus_screen.dart';
import 'sos_breathing_sheet.dart';

class V3SupportScreen extends ConsumerStatefulWidget {
  const V3SupportScreen({super.key});

  @override
  ConsumerState<V3SupportScreen> createState() => _V3SupportScreenState();
}

class _V3SupportScreenState extends ConsumerState<V3SupportScreen> {
  int _subTab = 0; // 0 = Recovery Tools, 1 = Do-Instead & 1,591 Bilingual Quotes
  ReviewOutcome _reviewOutcome = ReviewOutcome.clean;
  ReviewDifficulty _reviewDifficulty = ReviewDifficulty.easy;
  final TextEditingController _reviewNoteCtrl = TextEditingController();

  @override
  void dispose() {
    _reviewNoteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: _SubTabButton(
                  key: const Key('support_subtab_recovery'),
                  label: l10n.supportTabRecovery,
                  active: _subTab == 0,
                  onTap: () => setState(() => _subTab = 0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SubTabButton(
                  key: const Key('support_subtab_quotes'),
                  label: l10n.supportTabQuotes,
                  active: _subTab == 1,
                  onTap: () => setState(() => _subTab = 1),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _subTab == 1
              ? const FocusScreen()
              : _buildRecoveryView(context, ec, l10n),
        ),
      ],
    );
  }

  Widget _buildRecoveryView(BuildContext context, EndriamColors ec, AppLocalizations l10n) {
    final rec = ref.watch(v3RecoveryControllerProvider);
    final controller = ref.read(v3RecoveryControllerProvider.notifier);
    final todayReview = rec.reviewForDate(controller.todayKey);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
      children: [
        // 1. 1-Tap SOS Card
        Container(
          key: const Key('support_sos_card'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: ec.accentSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ec.accent),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.sosBannerTitle,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: ec.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    l10n.sosUrgesLoggedCount(rec.urgeLogs.length),
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: ec.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                l10n.sosBannerSubtitle,
                style: TextStyle(fontSize: 12.5, color: ec.textMuted),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('btn_start_sos'),
                  style: FilledButton.styleFrom(
                    backgroundColor: ec.accent,
                    foregroundColor: ec.bg,
                  ),
                  onPressed: () => showSosBreathingSheet(context, ref),
                  child: Text(
                    l10n.sosStartButton,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 2. Press-and-Hold Morning Pledge (showing top 3 reasons)
        _MorningPledgeCard(
          pledgedToday: rec.pledgedToday,
          top3Reasons: rec.top3Reasons,
          onPledgeComplete: controller.completeMorningPledge,
        ),

        const SizedBox(height: 16),

        // 3. Evening Review (Clean/Lapse, Easy/Hard, optional note)
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.eveningReviewTitle,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary),
              ),
              if (todayReview != null) ...[
                const SizedBox(height: 6),
                Text(
                  l10n.eveningReviewLoggedStatus(
                    todayReview.outcome == ReviewOutcome.clean
                        ? l10n.eveningReviewClean
                        : l10n.eveningReviewLapse,
                    todayReview.difficulty == ReviewDifficulty.easy
                        ? l10n.eveningReviewEasy
                        : l10n.eveningReviewHard,
                  ),
                  key: const Key('evening_review_logged_text'),
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: ec.accent),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                '1. How did today go?',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: ec.textMuted),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _ReviewOptionButton(
                      key: const Key('review_clean_chip'),
                      title: l10n.eveningReviewClean,
                      subtitle: 'Stayed on track',
                      selected: _reviewOutcome == ReviewOutcome.clean,
                      onTap: () => setState(() => _reviewOutcome = ReviewOutcome.clean),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ReviewOptionButton(
                      key: const Key('review_lapse_chip'),
                      title: l10n.eveningReviewLapse,
                      subtitle: 'Slipped, keep progress',
                      selected: _reviewOutcome == ReviewOutcome.lapse,
                      onTap: () => setState(() => _reviewOutcome = ReviewOutcome.lapse),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '2. How hard was today?',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: ec.textMuted),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _ReviewOptionButton(
                      key: const Key('review_easy_chip'),
                      title: l10n.eveningReviewEasy,
                      subtitle: 'Managed smoothly',
                      selected: _reviewDifficulty == ReviewDifficulty.easy,
                      onTap: () => setState(() => _reviewDifficulty = ReviewDifficulty.easy),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ReviewOptionButton(
                      key: const Key('review_hard_chip'),
                      title: l10n.eveningReviewHard,
                      subtitle: 'Fought strong urges',
                      selected: _reviewDifficulty == ReviewDifficulty.hard,
                      onTap: () => setState(() => _reviewDifficulty = ReviewDifficulty.hard),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('field_evening_note'),
                controller: _reviewNoteCtrl,
                decoration: InputDecoration(hintText: l10n.eveningReviewNoteHint),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('btn_save_evening_review'),
                  onPressed: () async {
                    await controller.saveEveningReview(
                      outcome: _reviewOutcome,
                      difficulty: _reviewDifficulty,
                      note: _reviewNoteCtrl.text,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(l10n.eveningReviewSaved),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                  },
                  child: Text(l10n.actionSave),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 4. Personal Reasons Manager (add, edit, reorder)
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.reasonsTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    key: const Key('btn_add_reason'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => _showReasonEditor(context, ref),
                    icon: EndriamIcon(LucideGlyph.plus, size: 15, color: ec.accent),
                    label: Text(l10n.reasonsAddButton, style: TextStyle(color: ec.accent)),
                  ),
                ],
              ),
              if (rec.reasons.isEmpty)
                Text(
                  l10n.reasonsEmptyHint,
                  style: TextStyle(fontSize: 12.5, color: ec.textMuted),
                )
              else
                for (var i = 0; i < rec.reasons.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Text(
                          '${i + 1}.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: i < 3 ? ec.accent : ec.textMuted,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: InkWell(
                            onTap: () => _showReasonEditor(context, ref, existing: rec.reasons[i]),
                            child: Text(
                              rec.reasons[i].text,
                              style: TextStyle(fontSize: 13.5, color: ec.textPrimary),
                            ),
                          ),
                        ),
                        IconButton(
                          key: Key('reason_up_${rec.reasons[i].id}'),
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.arrow_upward, size: 16),
                          onPressed: i > 0 ? () => controller.moveReason(i, i - 1) : null,
                        ),
                        IconButton(
                          key: Key('reason_down_${rec.reasons[i].id}'),
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.arrow_downward, size: 16),
                          onPressed:
                              i < rec.reasons.length - 1 ? () => controller.moveReason(i, i + 1) : null,
                        ),
                        IconButton(
                          key: Key('reason_del_${rec.reasons[i].id}'),
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          icon: EndriamIcon(LucideGlyph.trash, size: 15, color: ec.textMuted),
                          onPressed: () => controller.deleteReason(rec.reasons[i].id),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 5. Urgent Help & Non-Medical Safety Entry
        _CardBox(
          key: const Key('urgent_help_card'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.urgentHelpTitle,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary),
                    ),
                  ),
                  TextButton(
                    key: const Key('btn_edit_emergency_contact'),
                    onPressed: () => _showEmergencyContactSheet(context, ref, rec),
                    child: Text(l10n.urgentHelpEditContact, style: TextStyle(color: ec.accent)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                l10n.urgentHelpDisclaimer,
                style: TextStyle(fontSize: 12, color: ec.textMuted),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.urgentHelpContactLabel,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: ec.textPrimary),
              ),
              const SizedBox(height: 3),
              Text(
                (rec.emergencyContactName.isEmpty && rec.emergencyContactPhone.isEmpty)
                    ? l10n.urgentHelpContactEmpty
                    : '${rec.emergencyContactName}  •  ${rec.emergencyContactPhone}',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ec.accent),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.urgentHelpHelplines,
                style: TextStyle(fontSize: 12, color: ec.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showReasonEditor(
    BuildContext context,
    WidgetRef ref, {
    PersonalReason? existing,
  }) async {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final ctrl = TextEditingController(text: existing?.text ?? '');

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
              l10n.reasonsTitle,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ec.textPrimary),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('field_reason_text'),
              controller: ctrl,
              maxLines: 2,
              decoration: InputDecoration(hintText: l10n.reasonsFieldHint),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('btn_save_reason'),
                onPressed: () async {
                  if (ctrl.text.trim().isEmpty) return;
                  await ref.read(v3RecoveryControllerProvider.notifier).addOrUpdateReason(
                        existingId: existing?.id,
                        text: ctrl.text,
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

  Future<void> _showEmergencyContactSheet(
    BuildContext context,
    WidgetRef ref,
    V3RecoveryState rec,
  ) async {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(text: rec.emergencyContactName);
    final phoneCtrl = TextEditingController(text: rec.emergencyContactPhone);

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
              l10n.urgentHelpContactLabel,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ec.textPrimary),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('field_emergency_name'),
              controller: nameCtrl,
              decoration: InputDecoration(labelText: l10n.urgentHelpNameLabel),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('field_emergency_phone'),
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: l10n.urgentHelpPhoneLabel),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('btn_save_emergency_contact'),
                onPressed: () async {
                  await ref.read(v3RecoveryControllerProvider.notifier).saveEmergencyContact(
                        name: nameCtrl.text,
                        phone: phoneCtrl.text,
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

class _MorningPledgeCard extends StatefulWidget {
  final bool pledgedToday;
  final List<PersonalReason> top3Reasons;
  final Future<void> Function() onPledgeComplete;

  const _MorningPledgeCard({
    required this.pledgedToday,
    required this.top3Reasons,
    required this.onPledgeComplete,
  });

  @override
  State<_MorningPledgeCard> createState() => _MorningPledgeCardState();
}

class _MorningPledgeCardState extends State<_MorningPledgeCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _holdCtrl;

  @override
  void initState() {
    super.initState();
    _holdCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && !widget.pledgedToday) {
          widget.onPledgeComplete();
        }
      });
  }

  @override
  void dispose() {
    _holdCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);

    return _CardBox(
      key: const Key('morning_pledge_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.pledgeCardTitle,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary),
          ),
          const SizedBox(height: 6),
          if (widget.top3Reasons.isEmpty)
            Text(
              l10n.pledgeNoReasonsHint,
              style: TextStyle(fontSize: 12.5, color: ec.textMuted),
            )
          else ...[
            Text(
              l10n.pledgeTopReasonsHint,
              style: TextStyle(fontSize: 12, color: ec.textMuted),
            ),
            const SizedBox(height: 6),
            for (final r in widget.top3Reasons)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '• ${r.text}',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ec.textPrimary),
                ),
              ),
          ],
          const SizedBox(height: 12),
          if (widget.pledgedToday)
            Container(
              key: const Key('pledge_completed_badge'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              decoration: BoxDecoration(
                color: ec.accentSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ec.accent),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  EndriamIcon(LucideGlyph.check, size: 16, color: ec.accent),
                  const SizedBox(width: 8),
                  Text(
                    l10n.pledgeComplete,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: ec.accent),
                  ),
                ],
              ),
            )
          else
            GestureDetector(
              key: const Key('btn_hold_pledge'),
              onTapDown: (_) => _holdCtrl.forward(),
              onTapUp: (_) {
                if (_holdCtrl.status != AnimationStatus.completed) {
                  _holdCtrl.reverse();
                }
              },
              onTapCancel: () {
                if (_holdCtrl.status != AnimationStatus.completed) {
                  _holdCtrl.reverse();
                }
              },
              onLongPress: () {
                _holdCtrl.value = 1.0;
                widget.onPledgeComplete();
              },
              child: AnimatedBuilder(
                animation: _holdCtrl,
                builder: (context, _) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: double.infinity,
                          height: 44,
                          color: ec.surfaceSoft,
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: _holdCtrl.value,
                            child: Container(height: 44, color: ec.accent),
                          ),
                        ),
                        Text(
                          l10n.pledgeHoldPrompt,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _holdCtrl.value > 0.5 ? ec.bg : ec.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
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
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? ec.accentSoft : ec.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? ec.accent : ec.border),
        ),
        alignment: Alignment.center,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: active ? ec.accent : ec.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _CardBox extends StatelessWidget {
  final Widget child;
  const _CardBox({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ec.border),
      ),
      child: child,
    );
  }
}

class _ReviewOptionButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ReviewOptionButton({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Material(
      color: selected ? ec.accentSoft : ec.surfaceSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? ec.accent : ec.border, width: selected ? 1.4 : 1.0),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: selected ? ec.accent : ec.textPrimary,
                      ),
                    ),
                  ),
                  if (selected)
                    EndriamIcon(LucideGlyph.check, size: 14, color: ec.accent),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: ec.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
