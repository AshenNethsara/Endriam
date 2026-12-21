import 'package:endriam/core/theme/endriam_theme.dart';
import 'package:endriam/data/models/models.dart';
import 'package:endriam/features/focus/focus_screen.dart';
import 'package:endriam/l10n/generated/app_localizations.dart';
import 'package:endriam/state/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Toolkit tab renders Rescue Tasks & Quotes directly with zero Recovery sub-tab', (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          endriamProvider.overrideWith(
            (ref) => EndriamNotifier(
              ref,
              useDb: false,
              initialState: const EndriamState(
                loading: false,
                rescueTasks: [
                  RescueTask(id: 'rt1', title: 'Drink cold water & walk', duration: '3m'),
                ],
              ),
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: EndriamTheme.build(AppThemePreset.obsidian),
          home: const Scaffold(body: FocusScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Rescue Tasks & Quotes are visible directly
    expect(find.text('Drink cold water & walk'), findsOneWidget);
    // Removed Recovery sub-tab / SOS / Pledge controls are absent
    expect(find.byKey(const Key('btn_hold_pledge')), findsNothing);
    expect(find.byKey(const Key('btn_start_sos')), findsNothing);
    expect(find.text('Need Urgent Help?'), findsNothing);
  });
}
