import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/gamification/level_engine.dart';
import '../../core/services/gist_sync_service.dart';
import '../../core/services/google_drive_sync_service.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/endriam_emblems.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../core/widgets/endriam_snackbar.dart';
import '../../data/db/app_database.dart';
import '../../data/models/models.dart';
import '../../domain/calculators/savings_calculator.dart';
import '../../state/app_providers.dart';
import '../../state/v3_recovery_controller.dart';
import '../../state/v3_task_controller.dart';
import '../security/v3_security_settings_card.dart';
import 'app_update_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _openGuideChapter(BuildContext context, GuideChapter chapter, AppSettings settings) {
    final ec = context.ec;
    var isSi = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: ec.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isSi ? chapter.titleSi : chapter.titleEn,
                      style: isSi
                          ? EndriamTheme.sinhalaText(
                              TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary),
                              scale: settings.sinhalaFontScale,
                            )
                          : TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setModalState(() => isSi = !isSi),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: ec.accentSoft, borderRadius: BorderRadius.circular(8)),
                      child: Text(isSi ? 'EN' : 'සිං',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: ec.accent)),
                    ),
                  ),
                  const SizedBox(width: 4),
                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Close', style: TextStyle(color: ec.textMuted))),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                isSi ? chapter.summarySi : chapter.summaryEn,
                style: isSi
                    ? EndriamTheme.sinhalaText(
                        TextStyle(fontSize: 13.5, color: ec.textPrimary),
                        scale: settings.sinhalaFontScale,
                      )
                    : TextStyle(fontSize: 13 * settings.englishFontScale, height: 1.55, color: ec.textPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showSavingsUnitSheet(
    BuildContext context,
    WidgetRef ref, {
    SavingsUnitConfig? existing,
  }) async {
    final ec = context.ec;
    final unitCtrl = TextEditingController(text: existing?.unitLabel ?? '');
    final rateCtrl = TextEditingController(
      text: existing != null && existing.dailyRate > 0
          ? (existing.dailyRate == existing.dailyRate.roundToDouble()
              ? existing.dailyRate.round().toString()
              : existing.dailyRate.toString())
          : '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ec.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              existing == null ? 'Add Savings Unit' : 'Edit Savings Unit',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: ec.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('field_savings_unit'),
              controller: unitCtrl,
              decoration: const InputDecoration(
                labelText: 'Unit Label (e.g., LKR, USD, hrs, kcal)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('field_savings_rate'),
              controller: rateCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Daily Rate (amount saved per day)',
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('btn_save_savings'),
                onPressed: () async {
                  final parsed = double.tryParse(rateCtrl.text.trim()) ?? 0.0;
                  if (parsed <= 0) {
                    if (ctx.mounted) {
                      showEndriamSnackBar(
                        ctx,
                        'Enter a daily rate greater than 0.',
                        isWarning: true,
                      );
                    }
                    return;
                  }
                  await ref
                      .read(v3RecoveryControllerProvider.notifier)
                      .saveSavingsUnit(
                        existingId: existing?.id,
                        unitLabel: unitCtrl.text,
                        dailyRate: parsed,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (context.mounted) {
                    showEndriamSnackBar(
                      context,
                      existing == null
                          ? 'Savings unit added.'
                          : 'Savings unit updated.',
                    );
                  }
                },
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openCloudSyncModal(BuildContext context, WidgetRef ref) async {
    final ec = context.ec;
    var driveState = await GoogleDriveSyncService.instance.loadState();
    var cfg = await GistSyncService.instance.loadConfig();
    if (!context.mounted) return;
    final tokCtrl = TextEditingController(text: cfg.token);
    int providerTab = 0; // 0 = Google Drive (default), 1 = GitHub Secret Gist
    String statusMsg = '';
    bool busy = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: ec.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(18, 16, 18, MediaQuery.of(ctx).viewInsets.bottom + 24),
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
                      Text('Cloud Backup & Sync',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary)),
                      Text(
                        providerTab == 0
                            ? 'Private Google Drive appDataFolder • 100% Free'
                            : 'Private GitHub Secret Gist • Token stays on device',
                        style: TextStyle(fontSize: 10.5, color: ec.textMuted),
                      ),
                    ],
                  ),
                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Close', style: TextStyle(color: ec.textMuted))),
                ],
              ),
              const SizedBox(height: 10),
              // Provider Segmented Switcher
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: ec.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ec.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(9),
                        onTap: busy ? null : () => setModalState(() {
                          providerTab = 0;
                          statusMsg = '';
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: providerTab == 0 ? ec.accent : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Google Drive',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: providerTab == 0 ? Colors.black : ec.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(9),
                        onTap: busy ? null : () => setModalState(() {
                          providerTab = 1;
                          statusMsg = '';
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: providerTab == 1 ? ec.accent : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'GitHub Gist',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: providerTab == 1 ? Colors.black : ec.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (providerTab == 0) ...[
                // ---- GOOGLE DRIVE APP-DATA FOLDER SYNC ----
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ec.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ec.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              driveState.isSignedIn ? driveState.email : 'Not signed in',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: ec.textPrimary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              driveState.lastSync.isNotEmpty
                                  ? 'Last Drive sync: ${driveState.lastSync}'
                                  : 'Stores endriam_backup.json in private Drive app folder',
                              style: TextStyle(fontSize: 10.5, color: ec.textMuted),
                            ),
                          ],
                        ),
                      ),
                      if (driveState.isSignedIn)
                        TextButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  setModalState(() => busy = true);
                                  driveState = await GoogleDriveSyncService.instance.signOut();
                                  setModalState(() {
                                    busy = false;
                                    statusMsg = 'Signed out of Google Drive.';
                                  });
                                },
                          child: Text('Sign Out', style: TextStyle(color: ec.warn, fontSize: 11.5)),
                        )
                      else
                        FilledButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  setModalState(() {
                                    busy = true;
                                    statusMsg = 'Signing in with Google...';
                                  });
                                  try {
                                    driveState = await GoogleDriveSyncService.instance.signIn();
                                    setModalState(() => statusMsg = 'Connected: ${driveState.email}');
                                  } catch (e) {
                                    setModalState(() => statusMsg = e.toString().replaceFirst('Exception: ', ''));
                                  } finally {
                                    setModalState(() => busy = false);
                                  }
                                },
                          child: const Text('Sign in'),
                        ),
                    ],
                  ),
                ),
                if (statusMsg.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(statusMsg, style: TextStyle(fontSize: 11.5, color: ec.accent)),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: busy
                            ? null
                            : () async {
                                setModalState(() {
                                  busy = true;
                                  statusMsg = 'Uploading to Google Drive...';
                                });
                                try {
                                  final snap = await ref.read(backupRepositoryProvider).exportFullSnapshot();
                                  driveState = await GoogleDriveSyncService.instance.backupSnapshot(snap);
                                  setModalState(() => statusMsg = 'Backed up to Google Drive (${driveState.lastSync})!');
                                } catch (e) {
                                  setModalState(() => statusMsg = e.toString().replaceFirst('Exception: ', ''));
                                } finally {
                                  setModalState(() => busy = false);
                                }
                              },
                        child: const Text('Backup to Drive'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy
                            ? null
                            : () async {
                                setModalState(() {
                                  busy = true;
                                  statusMsg = 'Restoring from Google Drive...';
                                });
                                try {
                                  final snap = await GoogleDriveSyncService.instance.restoreSnapshot();
                                  await AppDatabase.instance.restoreSnapshot(snap);
                                  await ref.read(endriamProvider.notifier).reloadAll();
                                  await ref.read(v3TaskControllerProvider.notifier).load();
                                  await ref.read(v3RecoveryControllerProvider.notifier).load();
                                  driveState = await GoogleDriveSyncService.instance.loadState();
                                  setModalState(() => statusMsg = 'Google Drive backup restored!');
                                } catch (e) {
                                  setModalState(() => statusMsg = e.toString().replaceFirst('Exception: ', ''));
                                } finally {
                                  setModalState(() => busy = false);
                                }
                              },
                        child: const Text('Restore'),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                // ---- GITHUB SECRET GIST SYNC ----
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: tokCtrl,
                        obscureText: true,
                        decoration: InputDecoration(
                          hintText: 'Paste ghp_... token (gist scope)',
                          filled: true,
                          fillColor: ec.bg,
                          isDense: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    FilledButton(
                      onPressed: busy
                          ? null
                          : () async {
                              cfg = cfg.copyWith(token: tokCtrl.text.trim());
                              await GistSyncService.instance.saveConfig(cfg);
                              setModalState(() => statusMsg = cfg.isConnected ? 'Token saved on device.' : 'Token cleared.');
                            },
                      child: const Text('Save'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : () async {
                              setModalState(() {
                                busy = true;
                                statusMsg = 'Testing GitHub token...';
                              });
                              try {
                                final ok = await GistSyncService.instance.testConnection(tokCtrl.text);
                                setModalState(() => statusMsg = ok);
                              } catch (e) {
                                setModalState(() => statusMsg = e.toString().replaceFirst('Exception: ', ''));
                              } finally {
                                setModalState(() => busy = false);
                              }
                            },
                      child: const Text('Test Token'),
                    ),
                    const SizedBox(width: 8),
                    if (cfg.lastSync.isNotEmpty)
                      Text('Last sync: ${cfg.lastSync}', style: TextStyle(fontSize: 11, color: ec.textMuted)),
                  ],
                ),
                if (statusMsg.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(statusMsg, style: TextStyle(fontSize: 11.5, color: ec.accent)),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: busy
                            ? null
                            : () async {
                                setModalState(() {
                                  busy = true;
                                  statusMsg = 'Uploading backup...';
                                });
                                try {
                                  final snap = await ref.read(backupRepositoryProvider).exportFullSnapshot();
                                  cfg = await GistSyncService.instance
                                      .backupSnapshot(snap, overrideToken: tokCtrl.text);
                                  setModalState(() => statusMsg = 'Backed up to Secret Gist (${cfg.lastSync})!');
                                } catch (e) {
                                  setModalState(() => statusMsg = e.toString().replaceFirst('Exception: ', ''));
                                } finally {
                                  setModalState(() => busy = false);
                                }
                              },
                        child: const Text('Backup Now'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy
                            ? null
                            : () async {
                                setModalState(() {
                                  busy = true;
                                  statusMsg = 'Restoring backup...';
                                });
                                try {
                                  final snap = await GistSyncService.instance
                                      .restoreSnapshot(overrideToken: tokCtrl.text);
                                  await AppDatabase.instance.restoreSnapshot(snap);
                                  await ref.read(endriamProvider.notifier).reloadAll();
                                  await ref.read(v3TaskControllerProvider.notifier).load();
                                  await ref.read(v3RecoveryControllerProvider.notifier).load();
                                  setModalState(() => statusMsg = 'Cloud backup restored!');
                                } catch (e) {
                                  setModalState(() => statusMsg = e.toString().replaceFirst('Exception: ', ''));
                                } finally {
                                  setModalState(() => busy = false);
                                }
                              },
                        child: const Text('Restore'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ec = context.ec;
    final s = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final rec = ref.watch(v3RecoveryControllerProvider);
    final taskState = ref.watch(v3TaskControllerProvider);
    final taskCtrl = ref.read(v3TaskControllerProvider.notifier);
    final chaptersAsync = ref.watch(guideChaptersProvider);

    Widget chipGroup<T>(
      String title,
      String description,
      List<(T, String, String)> opts,
      T current,
      ValueChanged<T> onSelect,
    ) {
      final activeOpt = opts.where((o) => o.$1 == current).firstOrNull;
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ec.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ec.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: ec.textPrimary)),
            const SizedBox(height: 2),
            Text(description, style: TextStyle(fontSize: 11, color: ec.textMuted, height: 1.3)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: opts.map((o) {
                final active = o.$1 == current;
                return InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => onSelect(o.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: active ? ec.accent : ec.surfaceSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      o.$2,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: active ? Theme.of(context).colorScheme.onPrimary : ec.textMuted,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            if (activeOpt != null && activeOpt.$3.isNotEmpty) ...[
              const SizedBox(height: 7),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: ec.surfaceSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${activeOpt.$2}: ${activeOpt.$3}',
                  style: TextStyle(fontSize: 10.5, color: ec.textMuted, height: 1.3),
                ),
              ),
            ],
          ],
        ),
      );
    }

    Widget toggleRow(String label, String description, bool val, ValueChanged<bool> onChanged) {
      return InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => onChanged(!val),
        child: Container(
          margin: const EdgeInsets.only(bottom: 7),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: ec.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ec.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: ec.textPrimary)),
                    const SizedBox(height: 2),
                    Text(description, style: TextStyle(fontSize: 10.5, color: ec.textMuted, height: 1.3)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: val ? ec.accentSoft : ec.surfaceSoft,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  val ? 'ON' : 'OFF',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: val ? ec.accent : ec.textMuted),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      key: const PageStorageKey('settings_list'),
      physics: const ClampingScrollPhysics(),
      cacheExtent: 600,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
      children: [
        Text('Customize Gamification & Behavior',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: ec.accent)),
        const SizedBox(height: 2),
        Text('Every toggle updates Endriam instantly & saves offline',
            style: TextStyle(fontSize: 10.5, color: ec.textMuted)),
        const SizedBox(height: 10),

        // 0B. MULTI-UNIT SAVINGS CALCULATOR (Moved from Progress)
        Container(
          key: const Key('settings_savings_card'),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: ec.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ec.border),
          ),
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
                          'Savings Calculator Units',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: ec.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Track multiple currencies, hours, or custom units in Progress',
                          style: TextStyle(fontSize: 11, color: ec.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    key: const Key('btn_add_savings_unit'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => _showSavingsUnitSheet(context, ref),
                    icon: EndriamIcon(LucideGlyph.plus, size: 14, color: ec.accent),
                    label: Text(
                      'Add Unit',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: ec.accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (rec.savingsUnits.isEmpty)
                Text(
                  'No savings units configured yet. Tap Add Unit to start.',
                  style: TextStyle(fontSize: 11.5, color: ec.textMuted),
                )
              else
                for (final unit in rec.savingsUnits)
                  Container(
                    key: Key('savings_unit_row_${unit.id}'),
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: ec.surfaceSoft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                unit.unitLabel.isEmpty ? 'Units' : unit.unitLabel,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: ec.textPrimary,
                                ),
                              ),
                              Text(
                                '${SavingsCalculator.calculate(elapsed: const Duration(days: 1), dailyRate: unit.dailyRate, unitLabel: unit.unitLabel).formatAmount(unit.dailyRate)} / day',
                                style: TextStyle(fontSize: 11, color: ec.textMuted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: Key('savings_edit_${unit.id}'),
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          icon: EndriamIcon(LucideGlyph.editPencil, size: 15, color: ec.accent),
                          onPressed: () => _showSavingsUnitSheet(context, ref, existing: unit),
                        ),
                        IconButton(
                          key: Key('savings_del_${unit.id}'),
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          icon: EndriamIcon(LucideGlyph.trash, size: 15, color: ec.redTask),
                          onPressed: () async {
                            await ref
                                .read(v3RecoveryControllerProvider.notifier)
                                .deleteSavingsUnit(unit.id);
                            if (context.mounted) {
                              showEndriamSnackBar(
                                context,
                                'Removed savings unit.',
                                isWarning: true,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),

        // 0C. COIN RULES (Moved from Rewards)
        Container(
          key: const Key('settings_coin_rules_card'),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: ec.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ec.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Coin Rules',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: ec.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              _CoinStepperRow(
                key: const Key('stepper_earn_coins'),
                label: 'Earn per task',
                value: taskState.coinConfig.earnPerTask,
                min: 1,
                max: 100,
                onChanged: (v) => taskCtrl.updateCoinRules(earnPerTask: v, penaltyPerMiss: taskState.coinConfig.penaltyPerMiss),
              ),
              const SizedBox(height: 6),
              _CoinStepperRow(
                key: const Key('stepper_penalty_coins'),
                label: 'Penalty per miss',
                value: taskState.coinConfig.penaltyPerMiss,
                min: 0,
                max: 50,
                onChanged: (v) => taskCtrl.updateCoinRules(earnPerTask: taskState.coinConfig.earnPerTask, penaltyPerMiss: v),
              ),
            ],
          ),
        ),

        // 1. BILINGUAL PRACTICE GUIDE (4 Chapters Inline)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: ec.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ec.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  EndriamIcon(LucideGlyph.bookOpen, size: 16, color: ec.accent),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Bilingual Practice Guide',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: ec.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: ec.accentSoft, borderRadius: BorderRadius.circular(99)),
                    child: Text('EN • සිංහල', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: ec.accent)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              chaptersAsync.when(
                data: (chapters) => Column(
                  children: [
                    for (var i = 0; i < chapters.length; i++)
                      InkWell(
                        key: Key('btn_guide_$i'),
                        borderRadius: BorderRadius.circular(11),
                        onTap: () => _openGuideChapter(context, chapters[i], s),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: ec.surfaceSoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${i + 1}. ${chapters[i].titleEn}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: ec.textPrimary)),
                                    Text(
                                      chapters[i].titleSi,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: EndriamTheme.sinhalaText(
                                        TextStyle(fontSize: 11, color: ec.textMuted),
                                        scale: s.sinhalaFontScale,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text('Read ›', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: ec.accent)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                loading: () => const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator()),
                error: (_, __) => Text('Guide chapters unavailable', style: TextStyle(fontSize: 11, color: ec.textMuted)),
              ),
            ],
          ),
        ),

        // 2. TYPOGRAPHY & FONT SIZE (INDEPENDENT EN & SINHALA ABHAYA LIBRE)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: ec.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ec.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Typography & Font Size (EN • සිංහල)',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: ec.accent)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'English Font Size (Plus Jakarta Sans)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: ec.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${(s.englishFontScale * 100).round()}%',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: ec.accent)),
                ],
              ),
              Slider(
                key: const Key('slider_en_font'),
                value: s.englishFontScale,
                min: 0.85,
                max: 1.40,
                divisions: 11,
                onChanged: (v) => notifier.update(s.copyWith(englishFontScale: v)),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Sinhala Font Size (Abhaya Libre)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: ec.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${(s.sinhalaFontScale * 100).round()}%',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: ec.accent)),
                ],
              ),
              Slider(
                key: const Key('slider_si_font'),
                value: s.sinhalaFontScale,
                min: 0.95,
                max: 1.60,
                divisions: 13,
                onChanged: (v) => notifier.update(s.copyWith(sinhalaFontScale: v)),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: ec.surfaceSoft, borderRadius: BorderRadius.circular(11)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Live Preview', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: ec.textMuted)),
                    const SizedBox(height: 4),
                    Text(
                      'Small daily discipline compounds into freedom.',
                      style: TextStyle(fontSize: 12.5 * s.englishFontScale, color: ec.textPrimary),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'සියලු ධර්මයන්ට සිත පෙරටු වේ; සිත ශ්‍රේෂ්ඨ වේ.',
                      style: EndriamTheme.sinhalaText(
                        TextStyle(fontSize: 13, color: ec.textPrimary),
                        scale: s.sinhalaFontScale,
                      ),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => notifier.update(s.copyWith(englishFontScale: 1.0, sinhalaFontScale: 1.20)),
                  child: Text('Reset Defaults (100% / 120%)', style: TextStyle(fontSize: 11, color: ec.accent)),
                ),
              ),
            ],
          ),
        ),

        // 3. SELECTOR RULES (every option & sub-option described)
        chipGroup<AppThemePreset>(
          'App Theme',
          'Changes the color palette and OLED contrast across every screen.',
          const [
            (AppThemePreset.obsidian, 'Obsidian OLED', 'True-black background tuned for OLED battery savings and low night glare.'),
            (AppThemePreset.porcelain, 'Porcelain Light', 'Bright, crisp daylight surface with dark ink typography.'),
            (AppThemePreset.sage, 'Sage Calm', 'Soft muted green tones designed to reduce visual fatigue.'),
            (AppThemePreset.materialYou, 'Material You', 'Adapts accent colors dynamically to your Android wallpaper.'),
          ],
          s.themePreset,
          (v) => notifier.update(s.copyWith(themePreset: v)),
        ),
        chipGroup<HomeLayoutMode>(
          'Home Layout',
          'Controls information density on overview cards.',
          const [
            (HomeLayoutMode.bento, 'Hybrid Calm Bento', 'Balanced cards with generous breathing room for daily focus.'),
            (HomeLayoutMode.telemetry, 'Neuro-Telemetry', 'Compact metric-first cards for quick quantitative scanning.'),
          ],
          s.homeLayout,
          (v) => notifier.update(s.copyWith(homeLayout: v)),
        ),
        chipGroup<RankVibe>(
          'Rank Vibe',
          'Sets the naming theme for your progression ranks and titles.',
          const [
            (RankVibe.zen, 'Zen / Stoic', 'Calm, grounded rank titles inspired by mindfulness and stoicism.'),
            (RankVibe.neuro, 'Neuro-Focus', 'Performance and cognitive-training rank nomenclature.'),
            (RankVibe.scholar, 'Scholar', 'Academic mastery titles focused on steady learning.'),
          ],
          s.rankVibe,
          (v) => notifier.update(s.copyWith(rankVibe: v)),
        ),
        chipGroup<BadgeVisualStyle>(
          'Badge Visual Style',
          'Customizes how mastery badges and tier emblems are rendered.',
          const [
            (BadgeVisualStyle.foil, 'Metallic Foil', 'Diagonal metallic sheen with a fine rim border.'),
            (BadgeVisualStyle.enamel, '3D Enamel', 'Raised glossy pin with gradient depth, specular highlight, and drop shadow.'),
            (BadgeVisualStyle.flat, 'Crisp Duotone', 'Minimal flat borderless disc with a clean high-contrast vector icon.'),
            (BadgeVisualStyle.engraved, 'Engraved Coin', 'Medallion disc with an outer rim and dashed inner coin ring.'),
          ],
          s.badgeStyle,
          (v) => notifier.update(s.copyWith(badgeStyle: v)),
        ),
        // Live Badge Preview Strip
        Container(
          key: const Key('live_badge_preview_strip'),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: ec.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ec.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Live Badge Preview', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: ec.textMuted)),
              Row(
                children: [
                  MasteryBadgeWidget(glyph: LucideGlyph.shieldCheck, color: ec.badgeEmerald, tooltip: '14d Shield', unlocked: true, size: 34, style: s.badgeStyle),
                  const SizedBox(width: 8),
                  MasteryBadgeWidget(glyph: LucideGlyph.target, color: ec.badgeSapphire, tooltip: 'Laser Eye', unlocked: true, size: 34, style: s.badgeStyle),
                  const SizedBox(width: 8),
                  MasteryBadgeWidget(glyph: LucideGlyph.zap, color: ec.badgeAmber, tooltip: 'Iron Brake', unlocked: true, size: 34, style: s.badgeStyle),
                  const SizedBox(width: 8),
                  MasteryBadgeWidget(glyph: LucideGlyph.flame, color: ec.badgeCoral, tooltip: 'Red Slayer', unlocked: true, size: 34, style: s.badgeStyle),
                ],
              ),
            ],
          ),
        ),
        chipGroup<RewardMode>(
          'Reward Mode',
          'Determines how bonus rewards are paced as you complete tasks.',
          const [
            (RewardMode.predictable, 'Predictable', 'Consistent fixed reward for every completed action.'),
            (RewardMode.milestone, 'Milestone (Def)', 'Unlocks larger coin bonuses at 1d, 3d, 7d, 14d, 30d, 90d, and 1y streaks.'),
            (RewardMode.drops, 'Random Drops', 'Occasional surprise bonus drops on completions.'),
          ],
          s.rewardMode,
          (v) => notifier.update(s.copyWith(rewardMode: v)),
        ),
        chipGroup<ShopMode>(
          'Coins & Shop',
          'Choose how you want to spend coins earned from consistency.',
          const [
            (ShopMode.xpOnly, 'XP Only', 'Focus purely on progress metrics without spending coins.'),
            (ShopMode.inApp, 'In-App Unlocks', 'Use coins toward personal milestones and in-app goals.'),
            (ShopMode.realLife, 'Real-Life Shop', 'Redeem coins for your own custom real-world treats in Rewards.'),
          ],
          s.shopMode,
          (v) => notifier.update(s.copyWith(shopMode: v)),
        ),
        chipGroup<MissedDayRule>(
          'Missed Day Rule',
          'Sets how missing a scheduled Daily affects your momentum.',
          const [
            (MissedDayRule.grace, 'Never-Miss-Twice', 'A single missed day grants grace; avoid missing two days in a row.'),
            (MissedDayRule.finch, 'Gentle (Finch)', 'Zero harsh penalties—encourages calm return the next day.'),
            (MissedDayRule.hp, 'HP Damage', 'Applies stricter penalty tracking when scheduled dailies are skipped.'),
          ],
          s.missedRule,
          (v) => notifier.update(s.copyWith(missedRule: v)),
        ),
        chipGroup<PlanStructureMode>(
          'Plan Structure',
          'Defines how tasks are grouped in your planning workflow.',
          const [
            (PlanStructureMode.standard, 'Habits | Goals', 'Classic split between recurring habits and long-term goals.'),
            (PlanStructureMode.withTodos, '+ Quick To-Dos', 'Adds one-off checklists alongside your recurring routines.'),
            (PlanStructureMode.habitica, 'Habitica 3-Type', 'Separates Habits (+/-), scheduled Dailies, and one-time To-Dos.'),
          ],
          s.planStructure,
          (v) => notifier.update(s.copyWith(planStructure: v)),
        ),
        chipGroup<HeatmapStyle>(
          'Heatmap Visual Style',
          'Changes how your 4-Week Consistency Heatmap renders in Progress.',
          const [
            (HeatmapStyle.grid, 'Grid', 'Numbered square cells shaded by daily completion intensity.'),
            (HeatmapStyle.dotMatrix, 'Dot Matrix', 'Scalable circular dots that grow larger on stronger days.'),
            (HeatmapStyle.intensityBars, 'Intensity Bars', 'Vertical mini bar-chart columns inside each day cell.'),
            (HeatmapStyle.thermalWarm, 'Thermal Warm', 'Amber-to-coral heat gradient highlighting peak streaks.'),
          ],
          s.heatmapStyle,
          (v) => notifier.update(s.copyWith(heatmapStyle: v)),
        ),
        chipGroup<QuotePersistMode>(
          'Quote Persistence (On Reopen)',
          'Controls which quote appears when you reopen Toolkit Quotes.',
          const [
            (QuotePersistMode.dailyReset, 'Daily Reset', 'Shows one steady quote per day and refreshes automatically at midnight.'),
            (QuotePersistMode.alwaysFresh, 'Always Fresh', 'Picks a new quote every time you open the quotes reader.'),
            (QuotePersistMode.pinLastViewed, 'Pin Last Viewed', 'Keeps the last quote you read pinned until you press Next.'),
          ],
          s.quotePersist,
          (v) => notifier.update(s.copyWith(quotePersist: v)),
        ),

        const SizedBox(height: 4),
        // 4. BEHAVIOR TOGGLES (each with concise description)
        toggleRow(
          'Weekly Solo Quests',
          'Enables weekly self-challenge targets to keep routines engaging.',
          s.weeklyQuests,
          (v) => notifier.update(s.copyWith(weeklyQuests: v)),
        ),
        toggleRow(
          'Pause / Rest Mode',
          'Freezes streak and daily-miss penalties while you rest or travel.',
          s.restMode,
          (v) => notifier.update(s.copyWith(restMode: v)),
        ),
        toggleRow(
          'Red-Task +50% Anti-Procrastination',
          'Awards +50% bonus XP when you finally complete an overdue task.',
          s.redTaskEnabled,
          (v) => notifier.update(s.copyWith(redTaskEnabled: v)),
        ),
        toggleRow(
          '4-Week Consistency Heatmap',
          'Shows or hides the 28-day consistency heatmap card on the Progress tab.',
          s.showHeatmap,
          (v) => notifier.update(s.copyWith(showHeatmap: v)),
        ),
        toggleRow(
          'Wisdom Quotes',
          'Enables curated English & Sinhala wisdom quotes inside Toolkit.',
          s.showQuotes,
          (v) => notifier.update(s.copyWith(showQuotes: v)),
        ),
        toggleRow(
          'Calm Sound Effects',
          'Plays subtle, non-intrusive audio feedback on task completions.',
          s.soundEnabled,
          (v) => notifier.update(s.copyWith(soundEnabled: v)),
        ),
        toggleRow(
          'Haptic Feedback',
          'Triggers light tactile vibration when logging habits or claiming rewards.',
          s.hapticsEnabled,
          (v) => notifier.update(s.copyWith(hapticsEnabled: v)),
        ),
        toggleRow(
          'Daily Habit Reminders',
          'Allows local offline notifications for tasks with a reminder time set.',
          s.habitNotif,
          (v) => notifier.update(s.copyWith(habitNotif: v)),
        ),

        const SizedBox(height: 8),
        const V3SecuritySettingsCard(),

        // 5. CLOUD SYNC + OFFLINE JSON BACKUP
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            'Backup & Restore (Includes all tasks, logs, coins, bookmarks, and app settings; PIN stays device-local).',
            style: TextStyle(fontSize: 11, color: ec.textMuted, height: 1.3),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                key: const Key('btn_cloud_sync'),
                onPressed: () => _openCloudSyncModal(context, ref),
                icon: EndriamIcon(LucideGlyph.cloud, size: 16, color: Theme.of(context).colorScheme.onPrimary),
                label: const Text('Cloud Sync'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('btn_export_json'),
                onPressed: () async {
                  try {
                    await ref.read(backupRepositoryProvider).exportBackup();
                    if (context.mounted) {
                      showEndriamSnackBar(context, 'Offline JSON exported.');
                    }
                  } catch (e) {
                    if (context.mounted) {
                      showEndriamSnackBar(context, 'Export failed: $e', isWarning: true);
                    }
                  }
                },
                icon: EndriamIcon(LucideGlyph.download, size: 15, color: ec.accent),
                label: const Text('Export JSON'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const Key('btn_import_json'),
            onPressed: () async {
              final mode = await showDialog<RestoreMode>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Import Backup Mode'),
                  content: const Text(
                    'Choose Merge to keep your current data and add records from the backup, or Replace to overwrite local data with the backup.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Cancel'),
                    ),
                    OutlinedButton(
                      key: const Key('btn_restore_merge'),
                      onPressed: () => Navigator.of(ctx).pop(RestoreMode.merge),
                      child: const Text('Merge'),
                    ),
                    FilledButton(
                      key: const Key('btn_restore_replace'),
                      onPressed: () => Navigator.of(ctx).pop(RestoreMode.replace),
                      child: const Text('Replace'),
                    ),
                  ],
                ),
              );
              if (mode == null) return;
              try {
                final ok = await ref.read(backupRepositoryProvider).importBackup(mode: mode);
                if (ok) {
                  await ref.read(endriamProvider.notifier).reloadAll();
                  await ref.read(v3TaskControllerProvider.notifier).load();
                  await ref.read(v3RecoveryControllerProvider.notifier).load();
                  await ref.read(settingsProvider.notifier).reload();
                  await ref.read(bookmarkedQuotesProvider.notifier).reload();
                  if (context.mounted) {
                    showEndriamSnackBar(
                      context,
                      mode == RestoreMode.merge
                          ? 'Offline backup merged.'
                          : 'Offline backup restored.',
                    );
                  }
                }
              } catch (e) {
                if (context.mounted) {
                  showEndriamSnackBar(context, 'Import failed: $e', isWarning: true);
                }
              }
            },
            icon: EndriamIcon(LucideGlyph.upload, size: 15, color: ec.accent),
            label: const Text('Import Offline JSON Backup'),
          ),
        ),
        const SizedBox(height: 12),
        const AppUpdateCard(),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            key: const Key('btn_open_source_licenses'),
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'Endriam',
              applicationVersion: '3.5.0',
              applicationLegalese: 'GNU GPL v3.0 · Phosphor Icons & Fluent 3D Illustrations (MIT License)',
            ),
            child: Text(
              'Open-Source & Third-Party Licenses (GPL v3.0)',
              style: TextStyle(fontSize: 12.5, color: ec.textMuted),
            ),
          ),
        ),
      ],
    );
  }
}

class _CoinStepperRow extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const _CoinStepperRow({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final baseKey = key is ValueKey<String> ? (key as ValueKey<String>).value : label;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 12.5, color: ec.textPrimary),
          ),
        ),
        IconButton(
          key: Key('${baseKey}_minus'),
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline, size: 20),
        ),
        SizedBox(
          width: 34,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: ec.accent,
            ),
          ),
        ),
        IconButton(
          key: Key('${baseKey}_plus'),
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline, size: 20),
        ),
      ],
    );
  }
}
