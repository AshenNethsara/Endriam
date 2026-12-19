import 'dart:math';
import 'package:flutter/material.dart';

/// Exact Lucide-style 1.9px-2.2px vector icons matching Endriam Capacitor HTML v1.4.4.
enum LucideGlyph {
  todayBento,     // Bottom nav: Today (4-box dashboard)
  planCheck,      // Bottom nav: Plan (circle with check)
  trainBrain,     // Bottom nav: Train (brain hemispheres)
  patternsRadar,  // Bottom nav: Patterns (radar rings + sweep)
  settingsGear,   // Top bar: Settings gear
  chevronLeft,    // Back / Prev
  chevronRight,   // Next / Read
  flame,          // Streak / Red Slayer badge
  zap,            // Pace / Go-No-Go / Iron Brake badge
  trophy,         // Weekly Quest
  shieldCheck,    // 14d Shield badge
  target,         // Laser Eye badge
  editPencil,     // Edit habit/goal/todo
  trash,          // Delete
  grid,           // Schulte 5x5
  layers,         // Visual N-Back
  hash,           // Digit-Span
  playCircle,     // Start drill
  heart,          // HP indicator
  bookOpen,       // Practice Guide
  cloud,          // Cloud Sync
  download,       // Export JSON
  upload,         // Import JSON
  plus,           // Add
  bellAlert,      // Log Slip
  storefront,     // Reward Shop
  check,          // Checkmark
  xClose,         // Close
}

class EndriamIcon extends StatelessWidget {
  final LucideGlyph glyph;
  final double size;
  final Color? color;
  final double strokeWidth;

  const EndriamIcon(
    this.glyph, {
    super.key,
    this.size = 20,
    this.color,
    this.strokeWidth = 1.9,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Colors.white;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LucidePainter(glyph: glyph, color: c, strokeWidth: strokeWidth),
      ),
    );
  }
}

class _LucidePainter extends CustomPainter {
  final LucideGlyph glyph;
  final Color color;
  final double strokeWidth;

  _LucidePainter({required this.glyph, required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);

    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (glyph) {
      case LucideGlyph.todayBento:
        // <rect width="7" height="9" x="3" y="3" rx="2"/>
        // <rect width="7" height="5" x="14" y="3" rx="2"/>
        // <rect width="7" height="9" x="14" y="12" rx="2"/>
        // <rect width="7" height="5" x="3" y="16" rx="2"/>
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(3, 3, 7, 9), const Radius.circular(2)), p);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 3, 7, 5), const Radius.circular(2)), p);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 12, 7, 9), const Radius.circular(2)), p);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(3, 16, 7, 5), const Radius.circular(2)), p);
        break;

      case LucideGlyph.planCheck:
        // Circle + check
        canvas.drawCircle(const Offset(12, 12), 9.5, p);
        final ck = Path()
          ..moveTo(8.8, 12.2)
          ..lineTo(11.1, 14.5)
          ..lineTo(15.6, 9.8);
        canvas.drawPath(ck, p);
        break;

      case LucideGlyph.trainBrain:
        // Left & right brain lobes + center stem
        final left = Path()
          ..moveTo(12, 5.2)
          ..cubicTo(11.6, 3.2, 8.8, 2.8, 7.6, 4.6)
          ..cubicTo(5.2, 4.8, 3.8, 7.4, 5.0, 9.6)
          ..cubicTo(3.2, 11.0, 3.4, 14.4, 5.6, 15.6)
          ..cubicTo(5.4, 18.4, 8.2, 20.4, 10.8, 19.6)
          ..cubicTo(11.6, 19.4, 12.0, 18.6, 12.0, 17.8)
          ..lineTo(12, 5.2);
        final right = Path()
          ..moveTo(12, 5.2)
          ..cubicTo(12.4, 3.2, 15.2, 2.8, 16.4, 4.6)
          ..cubicTo(18.8, 4.8, 20.2, 7.4, 19.0, 9.6)
          ..cubicTo(20.8, 11.0, 20.6, 14.4, 18.4, 15.6)
          ..cubicTo(18.6, 18.4, 15.8, 20.4, 13.2, 19.6)
          ..cubicTo(12.4, 19.4, 12.0, 18.6, 12.0, 17.8);
        final fold = Path()
          ..moveTo(14.8, 13.0)
          ..quadraticBezierTo(12.8, 11.6, 12.0, 9.2)
          ..quadraticBezierTo(11.2, 11.6, 9.2, 13.0);
        canvas.drawPath(left, p);
        canvas.drawPath(right, p);
        canvas.drawPath(fold, p);
        break;

      case LucideGlyph.patternsRadar:
        // Outer radar arc + inner ring + center dot + sweep arm
        canvas.drawArc(Rect.fromCircle(center: Offset(12, 12), radius: 9.5), -0.6, 5.1, false, p);
        canvas.drawArc(Rect.fromCircle(center: Offset(12, 12), radius: 5.8), 0.2, 4.8, false, p);
        canvas.drawCircle(const Offset(12, 12), 2.0, p);
        canvas.drawLine(const Offset(13.4, 10.6), const Offset(19.0, 5.0), p);
        canvas.drawCircle(const Offset(4.5, 6.5), 0.8, fill);
        break;

      case LucideGlyph.settingsGear:
        // Clean Lucide gear with 8 teeth + center circle
        canvas.drawCircle(const Offset(12, 12), 3.1, p);
        final gear = Path();
        const teeth = 8;
        const rIn = 6.9;
        const rOut = 9.6;
        for (var i = 0; i < teeth; i++) {
          final a0 = (i * 2 * pi / teeth) - pi / 2;
          final a1 = a0 + 0.16;
          final a2 = a0 + 0.26;
          final a3 = a0 + (2 * pi / teeth) - 0.26;
          final a4 = a0 + (2 * pi / teeth) - 0.16;
          if (i == 0) {
            gear.moveTo(12 + rOut * cos(a0 - 0.16), 12 + rOut * sin(a0 - 0.16));
          }
          gear.lineTo(12 + rOut * cos(a1), 12 + rOut * sin(a1));
          gear.lineTo(12 + rIn * cos(a2), 12 + rIn * sin(a2));
          gear.lineTo(12 + rIn * cos(a3), 12 + rIn * sin(a3));
          gear.lineTo(12 + rOut * cos(a4), 12 + rOut * sin(a4));
        }
        gear.close();
        canvas.drawPath(gear, p);
        break;

      case LucideGlyph.chevronLeft:
        canvas.drawPath(Path()..moveTo(15, 18)..lineTo(9, 12)..lineTo(15, 6), p);
        break;

      case LucideGlyph.chevronRight:
        canvas.drawPath(Path()..moveTo(9, 18)..lineTo(15, 12)..lineTo(9, 6), p);
        break;

      case LucideGlyph.flame:
        final fl = Path()
          ..moveTo(12, 2.5)
          ..cubicTo(15.2, 6.2, 18.5, 9.2, 18.5, 14.0)
          ..arcToPoint(const Offset(5.5, 14.0), radius: const Radius.circular(6.5), clockwise: true)
          ..cubicTo(5.5, 11.5, 6.8, 9.6, 8.2, 8.4)
          ..cubicTo(8.0, 10.2, 9.2, 11.4, 10.6, 11.4)
          ..cubicTo(10.0, 8.5, 10.6, 5.2, 12, 2.5);
        canvas.drawPath(fl, p);
        break;

      case LucideGlyph.zap:
        final zp = Path()
          ..moveTo(13, 2)
          ..lineTo(3.5, 13.5)
          ..lineTo(12, 13.5)
          ..lineTo(11, 22)
          ..lineTo(20.5, 10.5)
          ..lineTo(12, 10.5)
          ..close();
        canvas.drawPath(zp, p);
        break;

      case LucideGlyph.trophy:
        canvas.drawPath(Path()..moveTo(6, 3)..lineTo(18, 3)..lineTo(18, 9.5)..arcToPoint(const Offset(6, 9.5), radius: const Radius.circular(6))..close(), p);
        canvas.drawPath(Path()..moveTo(6, 5)..lineTo(3.5, 5)..arcToPoint(const Offset(6, 10), radius: const Radius.circular(2.5), clockwise: false), p);
        canvas.drawPath(Path()..moveTo(18, 5)..lineTo(20.5, 5)..arcToPoint(const Offset(18, 10), radius: const Radius.circular(2.5), clockwise: true), p);
        canvas.drawLine(const Offset(12, 15.5), const Offset(12, 20), p);
        canvas.drawLine(const Offset(7.5, 20.5), const Offset(16.5, 20.5), p);
        break;

      case LucideGlyph.shieldCheck:
        final sh = Path()
          ..moveTo(12, 2.5)
          ..lineTo(19.5, 5.5)
          ..lineTo(19.5, 12)
          ..cubicTo(19.5, 16.8, 15.8, 19.8, 12, 21.5)
          ..cubicTo(8.2, 19.8, 4.5, 16.8, 4.5, 12)
          ..lineTo(4.5, 5.5)
          ..close();
        canvas.drawPath(sh, p);
        canvas.drawPath(Path()..moveTo(9, 12)..lineTo(11, 14)..lineTo(15, 10), p);
        break;

      case LucideGlyph.target:
        canvas.drawCircle(const Offset(12, 12), 9, p);
        canvas.drawCircle(const Offset(12, 12), 3.2, p);
        break;

      case LucideGlyph.editPencil:
        final pen = Path()
          ..moveTo(16.8, 3.6)
          ..lineTo(20.4, 7.2)
          ..lineTo(8.0, 19.6)
          ..lineTo(3.2, 20.8)
          ..lineTo(4.4, 16.0)
          ..close();
        canvas.drawPath(pen, p);
        break;

      case LucideGlyph.trash:
        canvas.drawLine(const Offset(3.5, 6), const Offset(20.5, 6), p);
        canvas.drawPath(Path()..moveTo(19, 6)..lineTo(18.2, 19.5)..quadraticBezierTo(18, 21, 16.5, 21)..lineTo(7.5, 21)..quadraticBezierTo(6, 21, 5.8, 19.5)..lineTo(5, 6), p);
        canvas.drawPath(Path()..moveTo(8.5, 6)..lineTo(8.5, 4)..quadraticBezierTo(8.5, 3, 9.5, 3)..lineTo(14.5, 3)..quadraticBezierTo(15.5, 3, 15.5, 4)..lineTo(15.5, 6), p);
        break;

      case LucideGlyph.grid:
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(3.5, 3.5, 7, 7), const Radius.circular(1.6)), p);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(13.5, 3.5, 7, 7), const Radius.circular(1.6)), p);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(3.5, 13.5, 7, 7), const Radius.circular(1.6)), p);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(13.5, 13.5, 7, 7), const Radius.circular(1.6)), p);
        break;

      case LucideGlyph.layers:
        canvas.drawPath(Path()..moveTo(12, 3)..lineTo(21, 8)..lineTo(12, 13)..lineTo(3, 8)..close(), p);
        canvas.drawPath(Path()..moveTo(3, 12.5)..lineTo(12, 17.5)..lineTo(21, 12.5), p);
        canvas.drawPath(Path()..moveTo(3, 16.5)..lineTo(12, 21.5)..lineTo(21, 16.5), p);
        break;

      case LucideGlyph.hash:
        canvas.drawLine(const Offset(4, 9), const Offset(20, 9), p);
        canvas.drawLine(const Offset(4, 15), const Offset(20, 15), p);
        canvas.drawLine(const Offset(10, 3.5), const Offset(8, 20.5), p);
        canvas.drawLine(const Offset(16, 3.5), const Offset(14, 20.5), p);
        break;

      case LucideGlyph.playCircle:
        canvas.drawCircle(const Offset(12, 12), 9.5, p);
        canvas.drawPath(Path()..moveTo(10, 8.5)..lineTo(16, 12)..lineTo(10, 15.5)..close(), fill);
        break;

      case LucideGlyph.heart:
        final ht = Path()
          ..moveTo(12, 20.5)
          ..cubicTo(6.5, 16.2, 3, 12.6, 3, 8.6)
          ..cubicTo(3, 5.6, 5.4, 3.5, 8.2, 3.5)
          ..cubicTo(9.9, 3.5, 11.3, 4.4, 12, 5.7)
          ..cubicTo(12.7, 4.4, 14.1, 3.5, 15.8, 3.5)
          ..cubicTo(18.6, 3.5, 21, 5.6, 21, 8.6)
          ..cubicTo(21, 12.6, 17.5, 16.2, 12, 20.5)
          ..close();
        canvas.drawPath(ht, fill);
        break;

      case LucideGlyph.bookOpen:
        canvas.drawPath(Path()..moveTo(2.5, 4.5)..lineTo(8.5, 4.5)..quadraticBezierTo(12, 4.5, 12, 8)..lineTo(12, 20)..quadraticBezierTo(12, 17.5, 9, 17.5)..lineTo(2.5, 17.5)..close(), p);
        canvas.drawPath(Path()..moveTo(21.5, 4.5)..lineTo(15.5, 4.5)..quadraticBezierTo(12, 4.5, 12, 8)..lineTo(12, 20)..quadraticBezierTo(12, 17.5, 15, 17.5)..lineTo(21.5, 17.5)..close(), p);
        break;

      case LucideGlyph.cloud:
        final cl = Path()
          ..moveTo(17.5, 19)
          ..lineTo(7, 19)
          ..arcToPoint(const Offset(6.2, 10.2), radius: const Radius.circular(4.4), clockwise: true)
          ..arcToPoint(const Offset(16.8, 9.2), radius: const Radius.circular(5.4), clockwise: true)
          ..arcToPoint(const Offset(17.5, 19), radius: const Radius.circular(4.8), clockwise: true)
          ..close();
        canvas.drawPath(cl, p);
        break;

      case LucideGlyph.download:
        canvas.drawPath(Path()..moveTo(12, 3)..lineTo(12, 15), p);
        canvas.drawPath(Path()..moveTo(7.5, 10.5)..lineTo(12, 15)..lineTo(16.5, 10.5), p);
        canvas.drawPath(Path()..moveTo(4, 16)..lineTo(4, 19)..quadraticBezierTo(4, 20.5, 5.5, 20.5)..lineTo(18.5, 20.5)..quadraticBezierTo(20, 20.5, 20, 19)..lineTo(20, 16), p);
        break;

      case LucideGlyph.upload:
        canvas.drawPath(Path()..moveTo(12, 15)..lineTo(12, 3), p);
        canvas.drawPath(Path()..moveTo(7.5, 7.5)..lineTo(12, 3)..lineTo(16.5, 7.5), p);
        canvas.drawPath(Path()..moveTo(4, 16)..lineTo(4, 19)..quadraticBezierTo(4, 20.5, 5.5, 20.5)..lineTo(18.5, 20.5)..quadraticBezierTo(20, 20.5, 20, 19)..lineTo(20, 16), p);
        break;

      case LucideGlyph.plus:
        canvas.drawLine(const Offset(12, 5), const Offset(12, 19), p);
        canvas.drawLine(const Offset(5, 12), const Offset(19, 12), p);
        break;

      case LucideGlyph.bellAlert:
        final bl = Path()
          ..moveTo(18, 15)
          ..lineTo(6, 15)
          ..lineTo(7.2, 12.8)
          ..lineTo(7.2, 9.5)
          ..arcToPoint(const Offset(16.8, 9.5), radius: const Radius.circular(4.8), clockwise: true)
          ..lineTo(16.8, 12.8)
          ..close();
        canvas.drawPath(bl, p);
        canvas.drawArc(Rect.fromCircle(center: Offset(12, 18.2), radius: 2.0), 0, pi, false, p);
        break;

      case LucideGlyph.storefront:
        canvas.drawPath(Path()..moveTo(3, 9)..lineTo(5, 4)..lineTo(19, 4)..lineTo(21, 9), p);
        canvas.drawLine(const Offset(3, 9), const Offset(21, 9), p);
        canvas.drawPath(Path()..moveTo(5, 9)..lineTo(5, 20)..lineTo(19, 20)..lineTo(19, 9), p);
        canvas.drawRect(const Rect.fromLTWH(9.5, 13.5, 5, 6.5), p);
        break;

      case LucideGlyph.check:
        canvas.drawPath(Path()..moveTo(5, 12.5)..lineTo(10, 17.5)..lineTo(19, 7.5), p);
        break;

      case LucideGlyph.xClose:
        canvas.drawLine(const Offset(6, 6), const Offset(18, 18), p);
        canvas.drawLine(const Offset(18, 6), const Offset(6, 18), p);
        break;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LucidePainter old) =>
      old.glyph != glyph || old.color != color || old.strokeWidth != strokeWidth;
}

/// Custom Minted Golden Coin SVG matching `coinSvg()` in Endriam HTML v1.4.4.
class MintedCoinIcon extends StatelessWidget {
  final double size;
  const MintedCoinIcon({super.key, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: RepaintBoundary(child: CustomPaint(painter: _MintedCoinPainter())),
    );
  }
}

class _MintedCoinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 28.0;
    canvas.save();
    canvas.scale(s, s);

    const center = Offset(14, 14);
    final grad = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFEF08A), Color(0xFFF59E0B), Color(0xFFB45309)],
    ).createShader(const Rect.fromLTWH(3, 3, 22, 22));

    canvas.drawCircle(center, 12.5, Paint()..shader = grad);
    canvas.drawCircle(
      center,
      12.5,
      Paint()
        ..color = const Color(0xFFFDE68A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );

    // Dashed inner minted ring
    final dashPaint = Paint()
      ..color = const Color(0xFF78350F).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    const segments = 14;
    for (var i = 0; i < segments; i++) {
      final a0 = (i * 2 * pi) / segments;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 9.3),
        a0,
        (2 * pi / segments) * 0.55,
        false,
        dashPaint,
      );
    }

    // 4-point star
    final star = Path()
      ..moveTo(14, 7.6)
      ..lineTo(16.1, 11.9)
      ..lineTo(20.5, 14)
      ..lineTo(16.1, 16.1)
      ..lineTo(14, 20.4)
      ..lineTo(11.9, 16.1)
      ..lineTo(7.5, 14)
      ..lineTo(11.9, 11.9)
      ..close();
    canvas.drawPath(star, Paint()..color = const Color(0xFFFEF9C3));
    canvas.drawPath(
      star,
      Paint()
        ..color = const Color(0xFF92400E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
