import 'package:flutter/material.dart';
import '../../domain/entities/v3_entities.dart';

/// Original Flutter-drawn 5-stage companion avatar:
/// Seed -> Sprout -> Sapling -> Young Tree -> Strong Tree.
/// Zero external artwork or dependencies; never regresses.
class CompanionAvatar extends StatelessWidget {
  final AvatarStage stage;
  final double size;
  final Color accentColor;
  final Color surfaceColor;

  const CompanionAvatar({
    super.key,
    required this.stage,
    this.size = 96,
    required this.accentColor,
    required this.surfaceColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CompanionPainter(
          stage: stage,
          accent: accentColor,
          surface: surfaceColor,
        ),
      ),
    );
  }
}

class _CompanionPainter extends CustomPainter {
  final AvatarStage stage;
  final Color accent;
  final Color surface;

  _CompanionPainter({
    required this.stage,
    required this.accent,
    required this.surface,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final groundY = h * 0.80;

    // Subtle circular backdrop
    final bgPaint = Paint()..color = accent.withValues(alpha: 0.10);
    canvas.drawCircle(Offset(cx, h * 0.50), w * 0.45, bgPaint);

    // Calm soil mound
    final soilPaint = Paint()..color = const Color(0xFF5D4636).withValues(alpha: 0.85);
    final soilRect = Rect.fromCenter(
      center: Offset(cx, groundY + h * 0.03),
      width: w * 0.54,
      height: h * 0.14,
    );
    canvas.drawOval(soilRect, soilPaint);

    final stemPaint = Paint()
      ..color = const Color(0xFF6B8E6E)
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final trunkPaint = Paint()
      ..color = const Color(0xFF7B5B42)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final leafLight = Paint()..color = accent;
    final leafDeep = Paint()..color = const Color(0xFF3E7C59);

    switch (stage) {
      case AvatarStage.seed:
        // Resting seed in soil
        final seedPaint = Paint()..color = const Color(0xFFC8A165);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, groundY - h * 0.04), width: w * 0.18, height: h * 0.13),
          seedPaint,
        );
        // Subtle life glint
        final glint = Paint()..color = accent.withValues(alpha: 0.65);
        canvas.drawCircle(Offset(cx, groundY - h * 0.15), w * 0.035, glint);
        break;

      case AvatarStage.sprout:
        // Short curved stem
        final path = Path()
          ..moveTo(cx, groundY)
          ..quadraticBezierTo(cx - w * 0.02, groundY - h * 0.14, cx, groundY - h * 0.24);
        canvas.drawPath(path, stemPaint);
        // Two tender leaves
        _drawLeaf(canvas, Offset(cx, groundY - h * 0.22), -0.65, w * 0.14, leafLight);
        _drawLeaf(canvas, Offset(cx, groundY - h * 0.22), 0.65, w * 0.14, leafDeep);
        break;

      case AvatarStage.sapling:
        trunkPaint.strokeWidth = w * 0.065;
        canvas.drawLine(Offset(cx, groundY), Offset(cx, groundY - h * 0.38), trunkPaint);
        // Small branches
        trunkPaint.strokeWidth = w * 0.035;
        canvas.drawLine(
          Offset(cx, groundY - h * 0.22),
          Offset(cx - w * 0.12, groundY - h * 0.31),
          trunkPaint,
        );
        canvas.drawLine(
          Offset(cx, groundY - h * 0.28),
          Offset(cx + w * 0.12, groundY - h * 0.36),
          trunkPaint,
        );
        // Foliage clusters
        canvas.drawCircle(Offset(cx, groundY - h * 0.44), w * 0.14, leafDeep);
        canvas.drawCircle(Offset(cx - w * 0.12, groundY - h * 0.35), w * 0.10, leafLight);
        canvas.drawCircle(Offset(cx + w * 0.12, groundY - h * 0.38), w * 0.10, leafLight);
        break;

      case AvatarStage.youngTree:
        trunkPaint.strokeWidth = w * 0.09;
        canvas.drawLine(Offset(cx, groundY), Offset(cx, groundY - h * 0.42), trunkPaint);
        // Layered canopy
        canvas.drawCircle(Offset(cx - w * 0.14, groundY - h * 0.42), w * 0.15, leafDeep);
        canvas.drawCircle(Offset(cx + w * 0.14, groundY - h * 0.42), w * 0.15, leafDeep);
        canvas.drawCircle(Offset(cx, groundY - h * 0.52), w * 0.18, leafLight);
        break;

      case AvatarStage.strongTree:
        // Soft warm aura behind full canopy
        final aura = Paint()..color = accent.withValues(alpha: 0.18);
        canvas.drawCircle(Offset(cx, groundY - h * 0.46), w * 0.36, aura);
        // Strong trunk + roots
        trunkPaint.strokeWidth = w * 0.11;
        canvas.drawLine(Offset(cx, groundY), Offset(cx, groundY - h * 0.44), trunkPaint);
        trunkPaint.strokeWidth = w * 0.05;
        canvas.drawLine(Offset(cx, groundY - h * 0.03), Offset(cx - w * 0.12, groundY + h * 0.02), trunkPaint);
        canvas.drawLine(Offset(cx, groundY - h * 0.03), Offset(cx + w * 0.12, groundY + h * 0.02), trunkPaint);
        // Rich layered canopy
        canvas.drawCircle(Offset(cx - w * 0.18, groundY - h * 0.42), w * 0.17, leafDeep);
        canvas.drawCircle(Offset(cx + w * 0.18, groundY - h * 0.42), w * 0.17, leafDeep);
        canvas.drawCircle(Offset(cx - w * 0.09, groundY - h * 0.55), w * 0.17, leafLight);
        canvas.drawCircle(Offset(cx + w * 0.09, groundY - h * 0.55), w * 0.17, leafLight);
        canvas.drawCircle(Offset(cx, groundY - h * 0.47), w * 0.19, leafLight);
        break;
    }
  }

  void _drawLeaf(Canvas canvas, Offset origin, double angle, double len, Paint paint) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(angle);
    final rect = Rect.fromLTWH(-len * 0.35, -len, len * 0.7, len);
    canvas.drawOval(rect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CompanionPainter oldDelegate) =>
      oldDelegate.stage != stage || oldDelegate.accent != accent || oldDelegate.surface != surface;
}
