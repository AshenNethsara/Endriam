import 'dart:async';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/services/github_updater_service.dart';
import 'core/services/notification_service.dart';
import 'core/theme/endriam_theme.dart';
import 'features/security/app_lock_gate.dart';
import 'features/shell/app_shell.dart';
import 'features/splash/minimal_splash_screen.dart';
import 'l10n/generated/app_localizations.dart';
import 'state/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Keep RAM footprint lean on 2 GB Android devices.
  PaintingBinding.instance.imageCache.maximumSizeBytes = 24 << 20;
  PaintingBinding.instance.imageCache.maximumSize = 60;
  // Initialize local notifications & timezone DB asynchronously so cold start never stalls.
  unawaited(NotificationService.instance.init().catchError((_) {}));
  // Automatically delete leftover downloaded APK files after an update has been installed.
  unawaited(const GitHubUpdaterService().cleanupLeftoverApks().catchError((_) => 0));
  runApp(const ProviderScope(child: EndriamApp()));
}

class EndriamApp extends ConsumerWidget {
  final bool showSplash;
  const EndriamApp({super.key, this.showSplash = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (themePreset, englishFontScale) = ref.watch(
      settingsProvider.select((s) => (s.themePreset, s.englishFontScale)),
    );
    final platformBrightness = MediaQuery.platformBrightnessOf(context);

    Widget buildApp({ColorScheme? lightDynamic, ColorScheme? darkDynamic}) {
      return MaterialApp(
        title: 'Endriam',
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: EndriamTheme.build(
          themePreset,
          dynamicLight: lightDynamic,
          dynamicDark: darkDynamic,
          platformBrightness: platformBrightness,
          englishFontScale: englishFontScale,
        ),
        home: MinimalSplashGate(enabled: showSplash, child: const AppLockGate(child: AppShell())),
      );
    }

    if (themePreset == AppThemePreset.materialYou) {
      return DynamicColorBuilder(
        builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) =>
            buildApp(lightDynamic: lightDynamic, darkDynamic: darkDynamic),
      );
    }
    return buildApp();
  }
}
