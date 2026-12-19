import 'package:flutter/material.dart';
import '../../core/theme/endriam_theme.dart';

/// Minimal OLED Splash Screen with Folded-Paper "E" emblem, wordmark,
/// subtitle, and subtle animated progress bar that fades cleanly into [child].
class MinimalSplashGate extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final bool enabled;

  const MinimalSplashGate({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1150),
    this.enabled = true,
  });

  @override
  State<MinimalSplashGate> createState() => _MinimalSplashGateState();
}

class _MinimalSplashGateState extends State<MinimalSplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _done = !widget.enabled;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    if (widget.enabled) {
      _controller.addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _done = true);
        }
      });
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: _done
          ? widget.child
          : Scaffold(
              key: const Key('minimal_splash_screen'),
              backgroundColor: ec.bg,
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        color: ec.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: ec.border),
                      ),
                      alignment: Alignment.center,
                      child: CustomPaint(
                        size: const Size(42, 42),
                        painter: _FoldedEPainter(accent: ec.accent),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Endriam',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        color: ec.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'DISCIPLINE · FOCUS · CLARITY',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                        color: ec.textMuted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: 96,
                      height: 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (_, __) => LinearProgressIndicator(
                            value: Curves.easeInOutCubic.transform(_controller.value),
                            backgroundColor: ec.surfaceSoft,
                            valueColor: AlwaysStoppedAnimation(ec.accent),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _FoldedEPainter extends CustomPainter {
  final Color accent;
  const _FoldedEPainter({required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 64.0;
    final sy = size.height / 64.0;
    final mainPath = Path()
      ..moveTo(16 * sx, 12 * sy)
      ..lineTo(48 * sx, 12 * sy)
      ..lineTo(42 * sx, 22 * sy)
      ..lineTo(26 * sx, 22 * sy)
      ..lineTo(26 * sx, 28 * sy)
      ..lineTo(42 * sx, 28 * sy)
      ..lineTo(37 * sx, 38 * sy)
      ..lineTo(26 * sx, 38 * sy)
      ..lineTo(26 * sx, 44 * sy)
      ..lineTo(48 * sx, 44 * sy)
      ..lineTo(42 * sx, 54 * sy)
      ..lineTo(16 * sx, 54 * sy)
      ..close();

    final spinePath = Path()
      ..moveTo(16 * sx, 12 * sy)
      ..lineTo(26 * sx, 22 * sy)
      ..lineTo(26 * sx, 44 * sy)
      ..lineTo(16 * sx, 54 * sy)
      ..close();

    canvas.drawPath(mainPath, Paint()..color = accent);
    canvas.drawPath(spinePath, Paint()..color = accent.withValues(alpha: 0.55));
  }

  @override
  bool shouldRepaint(covariant _FoldedEPainter old) => old.accent != accent;
}
