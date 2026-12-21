import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../core/widgets/endriam_snackbar.dart';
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
  int _subTab = 0; // 0 = Recovery Tools, 1 = Do-Instead & Bilingual Quotes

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

  Widget _buildRecoveryView(
    BuildContext context,
    EndriamColors ec,
    AppLocalizations l10n,
  ) {
    final rec = ref.watch(v3RecoveryControllerProvider);
    final controller = ref.read(v3RecoveryControllerProvider.notifier);
    final pledgedToday = rec.isPledgedOn(controller.todayKey);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
      children: [
        // 1. 1-Tap SOS Breathing Card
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
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: ec.textMuted,
                    ),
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

        // 2. Press-and-Hold Morning Pledge (midnight-safe dateKey)
        _MorningPledgeCard(
          pledgedToday: pledgedToday,
          onPledgeComplete: () async {
            await controller.completeMorningPledge();
            if (!context.mounted) return;
            showEndriamSnackBar(context, l10n.pledgeComplete);
          },
        ),
      ],
    );
  }
}

class _MorningPledgeCard extends StatefulWidget {
  final bool pledgedToday;
  final Future<void> Function() onPledgeComplete;

  const _MorningPledgeCard({
    required this.pledgedToday,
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
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: ec.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Commit calmly to staying steady and intentional today.',
            style: TextStyle(fontSize: 12.5, color: ec.textMuted),
          ),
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
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: ec.accent,
                    ),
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
                            color: _holdCtrl.value > 0.5
                                ? ec.bg
                                : ec.textPrimary,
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
