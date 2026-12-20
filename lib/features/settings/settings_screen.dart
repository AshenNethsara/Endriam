import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/gamification/level_engine.dart';
import '../../core/services/gist_sync_service.dart';
import '../../core/services/google_drive_sync_service.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/endriam_emblems.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../data/db/app_database.dart';
import '../../data/models/models.dart';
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
                                  final snap = await AppDatabase.instance.exportSnapshot();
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
                                  final snap = await AppDatabase.instance.exportSnapshot();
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
    final chaptersAsync = ref.watch(guideChaptersProvider);

    Widget chipGroup<T>(String title, List<(T, String)> opts, T current, ValueChanged<T> onSelect) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: ec.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ec.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: ec.textPrimary)),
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
          ],
        ),
      );
    }

    Widget toggleRow(String label, bool val, ValueChanged<bool> onChanged) {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: ec.textPrimary)),
              ),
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

        // 3. SELECTOR RULES (11 Selectors matching HTML 1:1)
        chipGroup<AppThemePreset>(
          'App Theme',
          const [
            (AppThemePreset.obsidian, 'Obsidian OLED'),
            (AppThemePreset.porcelain, 'Porcelain Light'),
            (AppThemePreset.sage, 'Sage Calm'),
            (AppThemePreset.materialYou, 'Material You'),
          ],
          s.themePreset,
          (v) => notifier.update(s.copyWith(themePreset: v)),
        ),
        chipGroup<HomeLayoutMode>(
          'Home Layout',
          const [
            (HomeLayoutMode.bento, 'Hybrid Calm Bento'),
            (HomeLayoutMode.telemetry, 'Neuro-Telemetry'),
          ],
          s.homeLayout,
          (v) => notifier.update(s.copyWith(homeLayout: v)),
        ),
        chipGroup<RankVibe>(
          'Rank Vibe',
          const [
            (RankVibe.zen, 'Zen / Stoic'),
            (RankVibe.neuro, 'Neuro-Focus'),
            (RankVibe.scholar, 'Scholar'),
          ],
          s.rankVibe,
          (v) => notifier.update(s.copyWith(rankVibe: v)),
        ),
        chipGroup<BadgeVisualStyle>(
          'Badge Visual Style',
          const [
            (BadgeVisualStyle.foil, 'Metallic Foil'),
            (BadgeVisualStyle.enamel, '3D Enamel'),
            (BadgeVisualStyle.flat, 'Crisp Duotone'),
            (BadgeVisualStyle.engraved, 'Engraved Coin'),
          ],
          s.badgeStyle,
          (v) => notifier.update(s.copyWith(badgeStyle: v)),
        ),
        // Live Badge Preview Strip
        Container(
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
                  MasteryBadgeWidget(glyph: LucideGlyph.shieldCheck, color: ec.badgeEmerald, tooltip: '14d Shield', unlocked: true, size: 32, style: s.badgeStyle),
                  const SizedBox(width: 8),
                  MasteryBadgeWidget(glyph: LucideGlyph.target, color: ec.badgeSapphire, tooltip: 'Laser Eye', unlocked: true, size: 32, style: s.badgeStyle),
                  const SizedBox(width: 8),
                  MasteryBadgeWidget(glyph: LucideGlyph.zap, color: ec.badgeAmber, tooltip: 'Iron Brake', unlocked: true, size: 32, style: s.badgeStyle),
                  const SizedBox(width: 8),
                  MasteryBadgeWidget(glyph: LucideGlyph.flame, color: ec.badgeCoral, tooltip: 'Red Slayer', unlocked: true, size: 32, style: s.badgeStyle),
                ],
              ),
            ],
          ),
        ),
        chipGroup<RewardMode>(
          'Reward Mode',
          const [
            (RewardMode.predictable, 'Predictable'),
            (RewardMode.milestone, 'Milestone (Def)'),
            (RewardMode.drops, 'Random Drops'),
          ],
          s.rewardMode,
          (v) => notifier.update(s.copyWith(rewardMode: v)),
        ),
        chipGroup<ShopMode>(
          'Coins & Shop',
          const [
            (ShopMode.xpOnly, 'XP Only'),
            (ShopMode.inApp, 'In-App Unlocks'),
            (ShopMode.realLife, 'Real-Life Shop'),
          ],
          s.shopMode,
          (v) => notifier.update(s.copyWith(shopMode: v)),
        ),
        chipGroup<MissedDayRule>(
          'Missed Day Rule',
          const [
            (MissedDayRule.grace, 'Never-Miss-Twice'),
            (MissedDayRule.finch, 'Gentle (Finch)'),
            (MissedDayRule.hp, 'HP Damage'),
          ],
          s.missedRule,
          (v) => notifier.update(s.copyWith(missedRule: v)),
        ),
        chipGroup<SlipRule>(
          'Slip Logging Rule',
          const [
            (SlipRule.awareness, '+10 Awareness XP'),
            (SlipRule.reset, 'Reset + Grace'),
            (SlipRule.hp, 'HP Cost'),
          ],
          s.slipRule,
          (v) => notifier.update(s.copyWith(slipRule: v)),
        ),
        chipGroup<PlanStructureMode>(
          'Plan Structure',
          const [
            (PlanStructureMode.standard, 'Habits | Goals'),
            (PlanStructureMode.withTodos, '+ Quick To-Dos'),
            (PlanStructureMode.habitica, 'Habitica 3-Type'),
          ],
          s.planStructure,
          (v) => notifier.update(s.copyWith(planStructure: v)),
        ),
        chipGroup<HeatmapStyle>(
          'Heatmap Visual Style',
          const [
            (HeatmapStyle.grid, 'Grid'),
            (HeatmapStyle.dotMatrix, 'Dot Matrix'),
            (HeatmapStyle.intensityBars, 'Intensity Bars'),
            (HeatmapStyle.thermalWarm, 'Thermal Warm'),
          ],
          s.heatmapStyle,
          (v) => notifier.update(s.copyWith(heatmapStyle: v)),
        ),
        chipGroup<QuotePersistMode>(
          'Quote Persistence (On Reopen)',
          const [
            (QuotePersistMode.dailyReset, 'Daily Reset'),
            (QuotePersistMode.alwaysFresh, 'Always Fresh'),
            (QuotePersistMode.pinLastViewed, 'Pin Last Viewed'),
          ],
          s.quotePersist,
          (v) => notifier.update(s.copyWith(quotePersist: v)),
        ),

        const SizedBox(height: 4),
        // 4. ALL 9 TOGGLES
        toggleRow('Weekly Solo Quests', s.weeklyQuests, (v) => notifier.update(s.copyWith(weeklyQuests: v))),
        toggleRow('Pause / Rest Mode', s.restMode, (v) => notifier.update(s.copyWith(restMode: v))),
        toggleRow('Red-Task +50% Anti-Procrastination', s.redTaskEnabled, (v) => notifier.update(s.copyWith(redTaskEnabled: v))),
        toggleRow('4-Week Consistency Heatmap', s.showHeatmap, (v) => notifier.update(s.copyWith(showHeatmap: v))),
        toggleRow('Daily 208 Wisdom Quotes', s.showQuotes, (v) => notifier.update(s.copyWith(showQuotes: v))),
        toggleRow('Calm Sound Effects', s.soundEnabled, (v) => notifier.update(s.copyWith(soundEnabled: v))),
        toggleRow('Haptic Feedback', s.hapticsEnabled, (v) => notifier.update(s.copyWith(hapticsEnabled: v))),
        toggleRow('Pre-Risk Shield Alerts (-30m)', s.preRiskNotif, (v) => notifier.update(s.copyWith(preRiskNotif: v))),
        toggleRow('Daily Habit Reminders', s.habitNotif, (v) => notifier.update(s.copyWith(habitNotif: v))),

        const SizedBox(height: 8),
        const V3SecuritySettingsCard(),

        // 5. CLOUD SYNC + OFFLINE JSON BACKUP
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
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Offline JSON exported')));
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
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
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          mode == RestoreMode.merge
                              ? 'Offline backup merged!'
                              : 'Offline backup restored!',
                        ),
                      ),
                    );
                  }
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Import failed: $e')));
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
              applicationVersion: '3.4.0',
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
