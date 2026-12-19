import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/endriam_emblems.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../state/app_providers.dart';
import '../patterns/patterns_screen.dart';
import '../plan/plan_screen.dart';
import '../settings/settings_screen.dart';
import '../today/today_screen.dart';
import '../focus/focus_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  DateTime? _lastBackPress;

  static const _screens = [
    TodayScreen(),
    PlanScreen(),
    FocusScreen(),
    PatternsScreen(),
  ];

  void _handleBack() {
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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Press back again to exit'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final idx = ref.watch(activeTabProvider);
    final settingsOpen = ref.watch(settingsOpenProvider);
    final dateStr = DateFormat('EEE, MMM d').format(DateTime.now());

    final (title, subtitle) = settingsOpen
        ? ('Settings', 'Customizable Engine')
        : switch (idx) {
            0 => ('Endriam', dateStr),
            1 => ('Plan', 'Habits & Goals'),
            2 => ('Focus Rescue', 'Do Instead & 1,591 Quotes'),
            _ => ('Patterns', 'Radar & 4-Week Heatmap'),
          };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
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
              if (settingsOpen)
                InkWell(
                  borderRadius: BorderRadius.circular(11),
                  onTap: () => ref.read(settingsOpenProvider.notifier).state = false,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: ec.surfaceSoft,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: ec.border),
                    ),
                    alignment: Alignment.center,
                    child: EndriamIcon(LucideGlyph.chevronLeft, size: 18, color: ec.textPrimary),
                  ),
                )
              else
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
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                key: const Key('btn_top_settings'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => ref.read(settingsOpenProvider.notifier).state = !settingsOpen,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: settingsOpen ? ec.accentSoft : ec.surfaceSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: settingsOpen ? ec.accent : ec.border),
                  ),
                  alignment: Alignment.center,
                  child: EndriamIcon(
                    LucideGlyph.settingsGear,
                    size: 19,
                    color: settingsOpen ? ec.accent : ec.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: settingsOpen
            ? const SettingsScreen()
            : _screens[idx.clamp(0, _screens.length - 1)],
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
                    label: 'Today',
                    active: !settingsOpen && idx == 0,
                    onTap: () {
                      ref.read(settingsOpenProvider.notifier).state = false;
                      ref.read(activeTabProvider.notifier).state = 0;
                    },
                  ),
                  _NavItem(
                    key: const Key('nav_plan'),
                    glyph: LucideGlyph.planCheck,
                    label: 'Plan',
                    active: !settingsOpen && idx == 1,
                    onTap: () {
                      ref.read(settingsOpenProvider.notifier).state = false;
                      ref.read(activeTabProvider.notifier).state = 1;
                    },
                  ),
                  _NavItem(
                    key: const Key('nav_focus'),
                    glyph: LucideGlyph.shieldCheck,
                    label: 'Focus',
                    active: !settingsOpen && idx == 2,
                    onTap: () {
                      ref.read(settingsOpenProvider.notifier).state = false;
                      ref.read(activeTabProvider.notifier).state = 2;
                    },
                  ),
                  _NavItem(
                    key: const Key('nav_patterns'),
                    glyph: LucideGlyph.patternsRadar,
                    label: 'Patterns',
                    active: !settingsOpen && idx == 3,
                    onTap: () {
                      ref.read(settingsOpenProvider.notifier).state = false;
                      ref.read(activeTabProvider.notifier).state = 3;
                    },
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
