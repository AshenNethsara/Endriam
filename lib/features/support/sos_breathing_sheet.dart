import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/app_providers.dart';
import '../../state/v3_recovery_controller.dart';

/// Opens the 1-tap offline SOS flow:
/// Step 1: 60-second Box Breathing (4s inhale -> 4s hold -> 4s exhale -> 4s hold)
/// Step 2: Pick a Do-Instead task + log urge timestamp.
Future<void> showSosBreathingSheet(BuildContext context, WidgetRef ref) async {
  final ec = context.ec;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ec.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => const _SosBreathingModal(),
  );
}

class _SosBreathingModal extends ConsumerStatefulWidget {
  const _SosBreathingModal();

  @override
  ConsumerState<_SosBreathingModal> createState() => _SosBreathingModalState();
}

class _SosBreathingModalState extends ConsumerState<_SosBreathingModal> {
  static const int totalSeconds = 60;
  int _remaining = totalSeconds;
  bool _inActionStep = false;
  bool _breathingFinished = false;
  String? _selectedRescueId;
  final TextEditingController _triggerCtrl = TextEditingController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remaining <= 1) {
        t.cancel();
        setState(() {
          _remaining = 0;
          _breathingFinished = true;
          _inActionStep = true;
        });
      } else {
        setState(() => _remaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _triggerCtrl.dispose();
    super.dispose();
  }

  /// 4-4-4-4 box breathing phase index (0=Inhale, 1=Hold, 2=Exhale, 3=Hold).
  int get _phaseIndex {
    final elapsed = totalSeconds - _remaining;
    return (elapsed ~/ 4) % 4;
  }

  int get _phaseSecondsLeft {
    final elapsed = totalSeconds - _remaining;
    return 4 - (elapsed % 4);
  }

  String _phaseLabel(AppLocalizations l10n) => switch (_phaseIndex) {
        0 => l10n.sosInhale,
        1 => l10n.sosHold,
        2 => l10n.sosExhale,
        _ => l10n.sosHold,
      };

  Future<void> _finishAndLogUrge() async {
    await ref.read(v3RecoveryControllerProvider.notifier).logUrge(
          triggerNote: _triggerCtrl.text,
          rescueTaskId: _selectedRescueId,
          breathingCompleted: _breathingFinished,
        );
    final rescueId = _selectedRescueId;
    if (rescueId != null) {
      unawaited(
        ref.read(endriamProvider.notifier).completeRescueTask(rescueId).catchError((_) {}),
      );
    }
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.sosUrgeLoggedToast),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final rescueTasks = ref.watch(endriamProvider.select((s) => s.rescueTasks));
    final topReasons = ref.watch(v3RecoveryControllerProvider.select((s) => s.top3Reasons));
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      key: const Key('sos_breathing_modal'),
      padding: EdgeInsets.fromLTRB(20, 18, 20, bottomInset + 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _inActionStep ? l10n.sosNextDoInstead : l10n.sosBreathingTitle,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ec.textPrimary),
                  ),
                ),
                IconButton(
                  icon: EndriamIcon(LucideGlyph.xClose, size: 18, color: ec.textMuted),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (!_inActionStep) ...[
              // Calm 4-4-4-4 animated breathing ring
              AnimatedContainer(
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeInOut,
                width: _phaseIndex == 0 || _phaseIndex == 1 ? 156 : 118,
                height: _phaseIndex == 0 || _phaseIndex == 1 ? 156 : 118,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ec.accentSoft,
                  border: Border.all(color: ec.accent, width: 2.5),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _phaseLabel(l10n),
                      key: const Key('sos_phase_label'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: ec.accent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_phaseSecondsLeft}s',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: ec.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '${_remaining}s',
                key: const Key('sos_countdown_text'),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ec.textMuted),
              ),
              if (topReasons.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ec.surfaceSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ec.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final r in topReasons)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            '• ${r.text}',
                            style: TextStyle(fontSize: 12.5, color: ec.textPrimary),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: const Key('btn_sos_skip_to_action'),
                  onPressed: () {
                    _timer?.cancel();
                    setState(() => _inActionStep = true);
                  },
                  child: Text(l10n.sosSkipToAction),
                ),
              ),
            ] else ...[
              // Step 2: Do-Instead Task selection + Urge log
              if (rescueTasks.isNotEmpty)
                Column(
                  children: [
                    for (final rt in rescueTasks.take(5))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: _selectedRescueId == rt.id ? ec.accentSoft : ec.surfaceSoft,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: _selectedRescueId == rt.id ? ec.accent : ec.border,
                            ),
                          ),
                          child: InkWell(
                            key: Key('sos_rescue_${rt.id}'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _selectedRescueId = rt.id),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          rt.title,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: ec.textPrimary,
                                          ),
                                        ),
                                        if (rt.duration.isNotEmpty)
                                          Text(
                                            rt.duration,
                                            style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (_selectedRescueId == rt.id)
                                    EndriamIcon(LucideGlyph.check, size: 16, color: ec.accent),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('field_sos_trigger'),
                controller: _triggerCtrl,
                decoration: InputDecoration(
                  hintText: l10n.sosTriggerNoteHint,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('btn_sos_finish_log'),
                  onPressed: _finishAndLogUrge,
                  child: Text(l10n.sosLogUrgeDone),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
