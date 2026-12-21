import 'dart:math';
import 'package:flutter/material.dart';
import '../../data/models/models.dart';
import '../theme/endriam_theme.dart';
import 'endriam_icons.dart';

/// Pure OLED "Break the Loop" Brand Emblem (retains FoldedPaperELogo name for compatibility)
class FoldedPaperELogo extends StatelessWidget {
  final double size;
  const FoldedPaperELogo({super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: RepaintBoundary(child: CustomPaint(painter: _BreakLoopLogoPainter())),
    );
  }
}

class _BreakLoopLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rrect = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, h), Radius.circular(w * 0.24));
    canvas.clipRRect(rrect);

    final bgPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.15),
        radius: 0.95,
        colors: [Color(0xFF0B0E14), Color(0xFF07090D)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    final cx = w * 0.455;
    final cy = h * 0.50;
    final r = w * 0.255;
    final ringPaint = Paint()
      ..color = const Color(0xFFF8FAFC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.088
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      0.58,
      2 * pi - 1.16,
      false,
      ringPaint,
    );

    final arrowPaint = Paint()
      ..color = const Color(0xFF10B981)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.088
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final arrowStart = Offset(cx + r * 0.25, cy);
    final arrowTip = Offset(w * 0.80, cy);
    canvas.drawLine(arrowStart, arrowTip, arrowPaint);
    final head = Path()
      ..moveTo(arrowTip.dx - w * 0.13, cy - h * 0.13)
      ..lineTo(arrowTip.dx, cy)
      ..lineTo(arrowTip.dx - w * 0.13, cy + h * 0.13);
    canvas.drawPath(head, arrowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Multi-style Mastery Badge with unmistakably distinct visual styles:
/// - foil: Metallic diagonal sheen + fine metallic rim
/// - enamel: Glossy 3D raised enamel pin (rich gradient fill, metallic rim, top specular sheen, drop shadow, white glyph)
/// - flat: Crisp Duotone (strictly flat borderless soft-tinted disc + saturated glyph)
/// - engraved: Engraved Coin (surface disc + outer rim + dashed inner coin ring)
class MasteryBadgeWidget extends StatelessWidget {
  final LucideGlyph glyph;
  final Color color;
  final String tooltip;
  final bool unlocked;
  final double size;
  final BadgeVisualStyle style;
  final VoidCallback? onTap;

  const MasteryBadgeWidget({
    super.key,
    required this.glyph,
    required this.color,
    required this.tooltip,
    this.unlocked = false,
    this.size = 34,
    this.style = BadgeVisualStyle.engraved,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final effective = unlocked ? color : ec.textMuted.withValues(alpha: 0.35);

    BoxDecoration deco;
    Color iconColor = effective;

    switch (style) {
      case BadgeVisualStyle.foil:
        deco = BoxDecoration(
          shape: BoxShape.circle,
          gradient: unlocked
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(color, Colors.white, 0.38)!.withValues(alpha: 0.45),
                    ec.surface,
                    color.withValues(alpha: 0.28),
                  ],
                )
              : null,
          color: unlocked ? null : ec.surfaceSoft,
          border: Border.all(color: effective, width: 1.5),
        );
        break;
      case BadgeVisualStyle.enamel:
        final topTone = Color.lerp(color, Colors.white, 0.24)!;
        final bottomTone = Color.lerp(color, Colors.black, 0.32)!;
        final rimColor = Color.lerp(color, Colors.white, 0.62)!;
        deco = BoxDecoration(
          shape: BoxShape.circle,
          gradient: unlocked
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [topTone, color, bottomTone],
                  stops: const [0.0, 0.52, 1.0],
                )
              : null,
          color: unlocked ? null : ec.surfaceSoft,
          border: Border.all(
            color: unlocked ? rimColor : effective,
            width: 2.2,
          ),
          boxShadow: unlocked
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.42),
                    offset: const Offset(0, 3),
                    blurRadius: 3,
                  ),
                ]
              : null,
        );
        iconColor = unlocked ? Colors.white : effective;
        break;
      case BadgeVisualStyle.flat:
        deco = BoxDecoration(
          shape: BoxShape.circle,
          color: unlocked ? color.withValues(alpha: 0.14) : ec.surfaceSoft,
        );
        iconColor = effective;
        break;
      case BadgeVisualStyle.engraved:
        deco = BoxDecoration(
          shape: BoxShape.circle,
          color: ec.surface,
          border: Border.all(color: effective, width: 1.5),
        );
        break;
    }

    Widget badge = Opacity(
      opacity: unlocked ? 1.0 : 0.42,
      child: Container(
        width: size,
        height: size,
        decoration: deco,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (style == BadgeVisualStyle.enamel && unlocked)
              CustomPaint(
                size: Size(size, size),
                painter: _EnamelGlossPainter(),
              ),
            if (style == BadgeVisualStyle.engraved)
              CustomPaint(
                size: Size(size, size),
                painter: _DashedCircleRingPainter(color: effective.withValues(alpha: 0.58)),
              ),
            EndriamIcon(
              glyph,
              size: size * (style == BadgeVisualStyle.flat ? 0.50 : 0.46),
              color: iconColor,
              strokeWidth: style == BadgeVisualStyle.enamel ? 2.3 : 2.1,
            ),
          ],
        ),
      ),
    );

    if (onTap != null) {
      badge = GestureDetector(onTap: onTap, child: badge);
    }
    return Tooltip(message: tooltip, child: badge);
  }
}

class _EnamelGlossPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      size.width * 0.16,
      size.height * 0.10,
      size.width * 0.68,
      size.height * 0.36,
    );
    final gloss = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.42),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.drawOval(rect, gloss);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DashedCircleRingPainter extends CustomPainter {
  final Color color;
  _DashedCircleRingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.38;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    const segs = 14;
    for (var i = 0; i < segs; i++) {
      final a = (i * 2 * pi) / segs;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), a, (2 * pi / segs) * 0.55, false, p);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCircleRingPainter old) => old.color != color;
}

/// 6-Tier Sculpted Vector Level Emblem (Sprout -> Hexagon -> Shield -> Lotus -> Crown -> Radiant Star)
class TierEmblem extends StatelessWidget {
  final int tierIndex; // 1..6
  final double size;
  final Color color;
  final BadgeVisualStyle style;

  const TierEmblem({
    super.key,
    required this.tierIndex,
    required this.color,
    this.size = 42,
    this.style = BadgeVisualStyle.engraved,
  });

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    BoxDecoration deco;
    Color strokeColor = color;
    switch (style) {
      case BadgeVisualStyle.foil:
        deco = BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(color, Colors.white, 0.35)!.withValues(alpha: 0.42),
              ec.surface,
              color.withValues(alpha: 0.24),
            ],
          ),
          border: Border.all(color: color.withValues(alpha: 0.72), width: 1.5),
        );
        break;
      case BadgeVisualStyle.enamel:
        deco = BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(color, Colors.white, 0.22)!,
              color,
              Color.lerp(color, Colors.black, 0.34)!,
            ],
            stops: const [0.0, 0.52, 1.0],
          ),
          border: Border.all(color: Color.lerp(color, Colors.white, 0.62)!, width: 2.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.40),
              offset: const Offset(0, 3),
              blurRadius: 3,
            ),
          ],
        );
        strokeColor = Colors.white;
        break;
      case BadgeVisualStyle.flat:
        deco = BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: color.withValues(alpha: 0.14),
        );
        break;
      case BadgeVisualStyle.engraved:
        deco = BoxDecoration(
          color: ec.surfaceSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.60), width: 1.4),
        );
        break;
    }

    return Container(
      width: size,
      height: size,
      decoration: deco,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (style == BadgeVisualStyle.enamel)
            CustomPaint(painter: _EnamelGlossPainter()),
          CustomPaint(
            painter: _TierEmblemPainter(
              tierIndex: tierIndex,
              color: strokeColor,
              engravedRing: style == BadgeVisualStyle.engraved,
            ),
          ),
        ],
      ),
    );
  }
}

class _TierEmblemPainter extends CustomPainter {
  final int tierIndex;
  final Color color;
  final bool engravedRing;
  _TierEmblemPainter({required this.tierIndex, required this.color, required this.engravedRing});

  @override
  void paint(Canvas canvas, Size size) {
    if (engravedRing) {
      final innerRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(3.2, 3.2, size.width - 6.4, size.height - 6.4),
        const Radius.circular(8.5),
      );
      canvas.drawRRect(
        innerRect,
        Paint()
          ..color = color.withValues(alpha: 0.36)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }

    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.28;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (tierIndex) {
      case 1: // Sprout
        canvas.drawLine(Offset(cx, cy + r), Offset(cx, cy - r * 0.2), stroke);
        final leftLeaf = Path()
          ..moveTo(cx, cy + r * 0.2)
          ..quadraticBezierTo(cx - r, cy - r * 0.2, cx - r * 0.7, cy - r * 0.85)
          ..quadraticBezierTo(cx - r * 0.1, cy - r * 0.6, cx, cy + r * 0.2);
        final rightLeaf = Path()
          ..moveTo(cx, cy + r * 0.05)
          ..quadraticBezierTo(cx + r, cy - r * 0.35, cx + r * 0.75, cy - r * 0.9)
          ..quadraticBezierTo(cx + r * 0.1, cy - r * 0.6, cx, cy + r * 0.05);
        canvas.drawPath(leftLeaf, stroke);
        canvas.drawPath(rightLeaf, stroke);
        break;
      case 2: // Hexagon Core
        final p = Path();
        for (var i = 0; i < 6; i++) {
          final a = (i * 60 - 90) * pi / 180;
          final pt = Offset(cx + r * cos(a), cy + r * sin(a));
          if (i == 0) p.moveTo(pt.dx, pt.dy); else p.lineTo(pt.dx, pt.dy);
        }
        p.close();
        canvas.drawPath(p, stroke);
        canvas.drawCircle(Offset(cx, cy), r * 0.32, stroke);
        break;
      case 3: // Shield Check
        final p = Path()
          ..moveTo(cx, cy - r)
          ..lineTo(cx + r * 0.82, cy - r * 0.55)
          ..lineTo(cx + r * 0.72, cy + r * 0.28)
          ..quadraticBezierTo(cx, cy + r * 1.05, cx, cy + r * 1.05)
          ..quadraticBezierTo(cx, cy + r * 1.05, cx - r * 0.72, cy + r * 0.28)
          ..lineTo(cx - r * 0.82, cy - r * 0.55)
          ..close();
        canvas.drawPath(p, stroke);
        final check = Path()
          ..moveTo(cx - r * 0.32, cy)
          ..lineTo(cx - r * 0.05, cy + r * 0.28)
          ..lineTo(cx + r * 0.38, cy - r * 0.24);
        canvas.drawPath(check, stroke);
        break;
      case 4: // Lotus
        final center = Path()
          ..moveTo(cx, cy - r)
          ..quadraticBezierTo(cx + r * 0.45, cy - r * 0.2, cx, cy + r * 0.75)
          ..quadraticBezierTo(cx - r * 0.45, cy - r * 0.2, cx, cy - r);
        final left = Path()
          ..moveTo(cx, cy + r * 0.75)
          ..quadraticBezierTo(cx - r * 1.05, cy + r * 0.35, cx - r * 0.85, cy - r * 0.45)
          ..quadraticBezierTo(cx - r * 0.3, cy - r * 0.1, cx, cy + r * 0.75);
        final right = Path()
          ..moveTo(cx, cy + r * 0.75)
          ..quadraticBezierTo(cx + r * 1.05, cy + r * 0.35, cx + r * 0.85, cy - r * 0.45)
          ..quadraticBezierTo(cx + r * 0.3, cy - r * 0.1, cx, cy + r * 0.75);
        canvas.drawPath(center, stroke);
        canvas.drawPath(left, stroke);
        canvas.drawPath(right, stroke);
        break;
      case 5: // Crown / Peak
        final m = Path()
          ..moveTo(cx - r, cy + r * 0.75)
          ..lineTo(cx - r * 0.45, cy - r * 0.55)
          ..lineTo(cx, cy + r * 0.1)
          ..lineTo(cx + r * 0.45, cy - r * 0.55)
          ..lineTo(cx + r, cy + r * 0.75)
          ..close();
        canvas.drawPath(m, stroke);
        canvas.drawCircle(Offset(cx, cy - r * 0.85), r * 0.16, Paint()..color = color);
        break;
      default: // Radiant Star
        final star = Path();
        for (var i = 0; i < 10; i++) {
          final rad = i.isEven ? r : r * 0.46;
          final a = (i * 36 - 90) * pi / 180;
          final pt = Offset(cx + rad * cos(a), cy + rad * sin(a));
          if (i == 0) star.moveTo(pt.dx, pt.dy); else star.lineTo(pt.dx, pt.dy);
        }
        star.close();
        canvas.drawPath(star, stroke);
        canvas.drawCircle(Offset(cx, cy), r * 0.24, stroke);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _TierEmblemPainter oldDelegate) =>
      oldDelegate.tierIndex != tierIndex ||
      oldDelegate.color != color ||
      oldDelegate.engravedRing != engravedRing;
}
