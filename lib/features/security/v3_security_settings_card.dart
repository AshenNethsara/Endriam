import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/privacy_widget_service.dart';
import '../../core/theme/endriam_theme.dart';
import '../../domain/calculators/insights_calculator.dart';
import '../../domain/calculators/pin_hasher.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/v3_recovery_controller.dart';
import '../../state/v3_security_controller.dart';
import '../../state/v3_task_controller.dart';

/// Phase 5 Settings Card for PIN Lock, Biometric Unlock, Hide in Recent Apps (FLAG_SECURE),
/// and Discreet Home-Screen Widget refresh.
class V3SecuritySettingsCard extends ConsumerWidget {
  const V3SecuritySettingsCard({super.key});

  Future<void> _showSetPinDialog(BuildContext context, WidgetRef ref) async {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations) ?? lookupAppLocalizations(const Locale('en'));
    final pin1 = TextEditingController();
    final pin2 = TextEditingController();
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(l10n.securityPinDialogTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('field_new_pin'),
                controller: pin1,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  hintText: l10n.securityPinEnterHint,
                  counterText: '',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('field_confirm_pin'),
                controller: pin2,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  hintText: l10n.securityPinConfirmHint,
                  counterText: '',
                  errorText: errorText,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.actionCancel),
            ),
            FilledButton(
              key: const Key('btn_confirm_set_pin'),
              onPressed: () async {
                final a = pin1.text.trim();
                final b = pin2.text.trim();
                if (!PinHasher.isValidPin(a)) {
                  setModalState(() => errorText = l10n.securityPinInvalidError);
                  return;
                }
                if (a != b) {
                  setModalState(() => errorText = l10n.securityPinMismatchError);
                  return;
                }
                await ref.read(v3SecurityControllerProvider.notifier).setPin(a);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(l10n.actionSave),
            ),
          ],
        ),
      ),
    );
    pin1.dispose();
    pin2.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ec = context.ec;
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations) ?? lookupAppLocalizations(const Locale('en'));
    final sec = ref.watch(v3SecurityControllerProvider);
    final recoveryEnabled = ref.watch(v3RecoveryControllerProvider.select((s) => s.recoveryEnabled));
    final secCtrl = ref.read(v3SecurityControllerProvider.notifier);

    return Padding(
      key: const Key('v3_security_settings_card'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: ec.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: ec.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile.adaptive(
            key: const Key('switch_recovery_mode'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsRecoveryModeTitle, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: ec.textPrimary)),
            subtitle: Text(l10n.settingsRecoveryModeSubtitle, style: TextStyle(fontSize: 11.5, color: ec.textMuted)),
            value: recoveryEnabled,
            onChanged: (v) => ref.read(v3RecoveryControllerProvider.notifier).setRecoveryEnabled(v),
          ),
          Divider(color: ec.border, height: 18),
          Text(
            l10n.securitySectionTitle,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: ec.textPrimary),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.securityPinLockTitle,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ec.textPrimary),
                    ),
                    Text(
                      sec.pinEnabled
                          ? l10n.securityPinLockSubtitleEnabled
                          : l10n.securityPinLockSubtitleDisabled,
                      style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                    ),
                  ],
                ),
              ),
              if (sec.pinEnabled)
                OutlinedButton(
                  key: const Key('btn_remove_pin'),
                  onPressed: () => secCtrl.removePin(),
                  child: Text(l10n.securityRemovePin),
                )
              else
                FilledButton(
                  key: const Key('btn_set_pin'),
                  onPressed: () => _showSetPinDialog(context, ref),
                  child: Text(l10n.securitySetPin),
                ),
            ],
          ),
          if (sec.pinEnabled) ...[
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              key: const Key('switch_biometric_unlock'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.securityBiometricTitle, style: TextStyle(fontSize: 13, color: ec.textPrimary)),
              subtitle: Text(l10n.securityBiometricSubtitle, style: TextStyle(fontSize: 11.5, color: ec.textMuted)),
              value: sec.biometricEnabled,
              onChanged: (v) => secCtrl.setBiometricEnabled(v),
            ),
          ],
          SwitchListTile.adaptive(
            key: const Key('switch_hide_recent_apps'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.securityHideRecentAppsTitle, style: TextStyle(fontSize: 13, color: ec.textPrimary)),
            subtitle: Text(l10n.securityHideRecentAppsSubtitle, style: TextStyle(fontSize: 11.5, color: ec.textMuted)),
            value: sec.hideInRecentApps,
            onChanged: (v) => secCtrl.setHideInRecentApps(v),
          ),
          Divider(color: ec.border, height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.widgetSectionTitle,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ec.textPrimary),
                    ),
                    Text(
                      l10n.widgetSectionSubtitle,
                      style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                key: const Key('btn_sync_widget'),
                onPressed: () async {
                  final tasks = ref.read(v3TaskControllerProvider);
                  final rec = ref.read(v3RecoveryControllerProvider);
                  final todayKey = ref.read(v3RecoveryControllerProvider.notifier).todayKey;
                  final stats = InsightsCalculator.computeStats(
                    dayStatusMap: InsightsCalculator.buildDayStatusMap(reviews: rec.reviews),
                    urgeLogs: rec.urgeLogs,
                    todayKey: todayKey,
                  );
                  final dailies = tasks.dailiesDueOn(todayKey);
                  final doneCount = dailies.where((d) => tasks.isDailyCompletedOn(d.id, todayKey)).length;
                  await PrivacyWidgetService.updateDiscreetWidget(
                    completedToday: doneCount,
                    dueToday: dailies.length,
                    cleanStreakDays: stats.currentCleanStreak,
                  );
                },
                child: Text(l10n.widgetSyncNow),
              ),
            ],
          ),
        ],
      ),
        ),
      ),
    );
  }
}
