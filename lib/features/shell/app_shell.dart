import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/endriam_emblems.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/app_providers.dart';
import '../../state/v3_task_controller.dart';
import '../focus/focus_screen.dart';
import '../progress/v3_progress_screen.dart';
import '../rewards/v3_rewards_screen.dart';
import '../settings/settings_screen.dart';
import '../today/v3_today_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  DateTime? _lastBackPress;

  // 4-Tab Architecture:
  // 0: Today    -> V3TodayScreen (Habits, Dailies, To-Dos)
  // 1: Progress -> V3ProgressScreen (Auto-Status Calendar, 4-Week Heatmap, Stats, Savings)
  // 2: Rewards  -> V3RewardsScreen (Coins, Custom Shop, Streak Milestones, Activity)
  // 3: Toolkit  -> FocusScreen (Rescue Tasks + 1,591 Bilingual Quotes)
  static const _screens = [
    V3TodayScreen(),
    V3ProgressScreen(),
    V3RewardsScreen(),
    FocusScreen(),
  ];

  void _handleBack() {
    if (_scaffoldKey.currentState?.isEndDrawerOpen ?? false) {
      Navigator.of(context).pop();
      return;
    }
    final settingsOpen = ref.read(settingsOpenProvider);
    if (settingsOpen) {
      ref.read(settingsOpenProvider.notifier).state = false;
      return;
    }
    final idx = ref.read(activeTabProvider);
    if (idx != 0) {
      ref.read(activeTabProvider.notifier).state = 0;
      return;
    }
    final now = DateTime.now();
    if (_lastBackPress != null && now.difference(_lastBackPress!).inMilliseconds < 2000) {
      SystemNavigator.pop();
      return;
    }
    _lastBackPress = now;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.pressBackToExit),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final l10n = AppLocalizations.of(context);
    final idx = ref.watch(activeTabProvider);
    final settingsOpen = ref.watch(settingsOpenProvider);
    final coinBalance = ref.watch(v3TaskControllerProvider.select((s) => s.coinBalance));
    final dateStr = DateFormat('EEE, MMM d').format(DateTime.now());

    final (title, subtitle) = settingsOpen
        ? (l10n.navSettings, l10n.subtitleSettings)
        : switch (idx) {
            0 => (l10n.appTitle, dateStr),
            1 => (l10n.navProgress, l10n.subtitleProgress),
            2 => (l10n.navRewards, l10n.subtitleRewards),
            _ => (l10n.navSupport, l10n.subtitleSupport),
          };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: ec.bg,
        appBar: AppBar(
          backgroundColor: ec.bg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 58,
          shape: Border(bottom: BorderSide(color: ec.border, width: 1)),
          titleSpacing: 16,
          title: Row(
            children: [
              const FoldedPaperELogo(size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: ec.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: ec.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            if (idx == 0)
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    key: const Key('top_coins_pill'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => ref.read(activeTabProvider.notifier).state = 2,
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: ec.accentSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ec.accent.withValues(alpha: 0.55)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.monetization_on_outlined,
                            size: 16,
                            color: ec.accent,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '$coinBalance',
                            key: const Key('today_coins_chip'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: ec.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                key: const Key('btn_top_settings'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (ctx) {
                      final sec = ctx.ec;
                      final sl10n = AppLocalizations.of(ctx);
                      return Scaffold(
                        key: const Key('settings_drawer'),
                        backgroundColor: sec.bg,
                        appBar: AppBar(
                          backgroundColor: sec.bg,
                          surfaceTintColor: Colors.transparent,
                          elevation: 0,
                          scrolledUnderElevation: 0,
                          shape: Border(bottom: BorderSide(color: sec.border, width: 1)),
                          title: Text(
                            sl10n.navSettings,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: sec.textPrimary,
                            ),
                          ),
                        ),
                        body: const SettingsScreen(),
                      );
                    },
                  ),
                ),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: ec.surfaceSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ec.border),
                  ),
                  alignment: Alignment.center,
                  child: EndriamIcon(
                    LucideGlyph.settingsGear,
                    size: 19,
                    color: ec.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: _screens[idx.clamp(0, _screens.length - 1)],
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: ec.surface,
            border: Border(top: BorderSide(color: ec.border)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  _NavItem(
                    key: const Key('nav_today'),
                    glyph: LucideGlyph.todayBento,
                    label: l10n.navToday,
                    active: idx == 0,
                    onTap: () => ref.read(activeTabProvider.notifier).state = 0,
                  ),
                  _NavItem(
                    key: const Key('nav_progress'),
                    glyph: LucideGlyph.patternsRadar,
                    label: l10n.navProgress,
                    active: idx == 1,
                    onTap: () => ref.read(activeTabProvider.notifier).state = 1,
                  ),
                  _NavItem(
                    key: const Key('nav_rewards'),
                    glyph: LucideGlyph.storefront,
                    label: l10n.navRewards,
                    active: idx == 2,
                    onTap: () => ref.read(activeTabProvider.notifier).state = 2,
                  ),
                  _NavItem(
                    key: const Key('nav_support'),
                    glyph: LucideGlyph.zap,
                    label: l10n.navSupport,
                    active: idx == 3,
                    onTap: () => ref.read(activeTabProvider.notifier).state = 3,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final LucideGlyph glyph;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    super.key,
    required this.glyph,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: active ? ec.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EndriamIcon(
                glyph,
                size: 20,
                color: active ? ec.accent : ec.textMuted,
                strokeWidth: active ? 2.1 : 1.9,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active ? ec.accent : ec.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
