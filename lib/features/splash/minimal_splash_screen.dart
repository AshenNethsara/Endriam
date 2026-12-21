import 'package:flutter/material.dart';
import '../../core/theme/endriam_theme.dart';

/// Minimal OLED Splash Screen with "Break the Loop" emblem, wordmark,
/// subtitle, and subtle animated progress bar that fades cleanly into [child].
class MinimalSplashGate extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final bool enabled;

  const MinimalSplashGate({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 420),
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
      duration: const Duration(milliseconds: 180),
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
                        size: const Size(44, 44),
                        painter: _BreakTheLoopPainter(
                          ringColor: ec.textPrimary,
                          accent: ec.accent,
                        ),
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

class _BreakTheLoopPainter extends CustomPainter {
  final Color ringColor;
  final Color accent;
  const _BreakTheLoopPainter({required this.ringColor, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 66.0;
    canvas.save();
    canvas.scale(scale, scale);
    canvas.translate(-21.0, -21.0);

    const cx = 50.5;
    const cy = 54.0;
    const r = 23.5;
    const sw = 8.6;

    final ringPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.butt
      ..isAntiAlias = true;

    const startAngle = 34.0 * 3.141592653589793 / 180.0;
    const sweepAngle = 292.0 * 3.141592653589793 / 180.0;
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(cx, cy), radius: r),
      startAngle,
      sweepAngle,
      false,
      ringPaint,
    );

    const shaftH = sw * 0.86;
    const topY = cy - shaftH / 2;
    const botY = cy + shaftH / 2;
    const headTop = cy - shaftH * 1.15;
    const headBot = cy + shaftH * 1.15;

    final arrow = Path()
      ..moveTo(44.5, topY)
      ..lineTo(69.0, topY)
      ..lineTo(64.5, headTop)
      ..lineTo(73.2, headTop)
      ..lineTo(83.2, cy)
      ..lineTo(73.2, headBot)
      ..lineTo(64.5, headBot)
      ..lineTo(69.0, botY)
      ..lineTo(44.5, botY)
      ..close();

    canvas.drawPath(
      arrow,
      Paint()
        ..color = accent
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BreakTheLoopPainter oldDelegate) =>
      oldDelegate.ringColor != ringColor || oldDelegate.accent != accent;
}
