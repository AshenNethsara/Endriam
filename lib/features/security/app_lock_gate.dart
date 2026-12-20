import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/endriam_emblems.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/v3_security_controller.dart';

/// Wraps the main app shell and enforces PIN / Biometric lock when enabled.
/// Discreet by design: never reveals any habit or recovery details on the lock screen.
class AppLockGate extends ConsumerStatefulWidget {
  final Widget child;
  const AppLockGate({super.key, required this.child});

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate> with WidgetsBindingObserver {
  final TextEditingController _pinCtrl = TextEditingController();
  bool _showError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pinCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      ref.read(v3SecurityControllerProvider.notifier).lockIfEnabled();
    }
  }

  Future<void> _submitPin() async {
    final ok = await ref.read(v3SecurityControllerProvider.notifier).unlockWithPin(_pinCtrl.text.trim());
    if (!mounted) return;
    if (ok) {
      _pinCtrl.clear();
      setState(() => _showError = false);
    } else {
      setState(() => _showError = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sec = ref.watch(v3SecurityControllerProvider);
    if (!sec.isLocked) {
      return widget.child;
    }

    final ec = context.ec;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      key: const Key('app_lock_screen'),
      backgroundColor: ec.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FoldedPaperELogo(size: 54),
                  const SizedBox(height: 16),
                  Text(
                    l10n.securityLockScreenTitle,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: ec.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.securityLockScreenSubtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: ec.textMuted),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    key: const Key('field_unlock_pin'),
                    controller: _pinCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: l10n.securityPinEnterHint,
                      counterText: '',
                      errorText: _showError ? l10n.securityWrongPinError : null,
                    ),
                    onSubmitted: (_) => _submitPin(),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('btn_unlock_pin'),
                      onPressed: _submitPin,
                      child: Text(l10n.securityUnlockButton),
                    ),
                  ),
                  if (sec.biometricEnabled) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        key: const Key('btn_unlock_biometric'),
                        onPressed: () =>
                            ref.read(v3SecurityControllerProvider.notifier).unlockWithBiometrics(),
                        child: Text(l10n.securityUseBiometricButton),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
