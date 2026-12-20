import 'package:flutter/material.dart';
import '../../data/models/models.dart';
import '../../domain/entities/v3_entities.dart';

/// 5-stage Companion Tree Avatar with 3 user-selectable visual styles:
/// Flat Modern, Glowing Line-Art, and Low-Poly Geometric.
/// Seed -> Sprout -> Sapling -> Young Tree -> Strong Tree; never regresses.
class CompanionAvatar extends StatelessWidget {
  final AvatarStage stage;
  final CompanionTreeStyle style;
  final double size;
  final Color accentColor;
  final Color surfaceColor;

  const CompanionAvatar({
    super.key,
    required this.stage,
    this.style = CompanionTreeStyle.flatModern,
    this.size = 96,
    required this.accentColor,
    required this.surfaceColor,
  });

  static String folderForStyle(CompanionTreeStyle style) => switch (style) {
        CompanionTreeStyle.flatModern => 'flat_modern',
        CompanionTreeStyle.lineArt => 'line_art',
        CompanionTreeStyle.lowPoly => 'low_poly',
      };

  static String labelForStyle(CompanionTreeStyle style) => switch (style) {
        CompanionTreeStyle.flatModern => 'Flat',
        CompanionTreeStyle.lineArt => 'Line Art',
        CompanionTreeStyle.lowPoly => 'Low-Poly',
      };

  static String assetForStage(
    AvatarStage stage, {
    CompanionTreeStyle style = CompanionTreeStyle.flatModern,
  }) {
    final folder = folderForStyle(style);
    final file = switch (stage) {
      AvatarStage.seed => 'stage_1_seed.png',
      AvatarStage.sprout => 'stage_2_sprout.png',
      AvatarStage.sapling => 'stage_3_sapling.png',
      AvatarStage.youngTree => 'stage_4_young_tree.png',
      AvatarStage.strongTree => 'stage_5_strong_tree.png',
    };
    return 'assets/companion/$folder/$file';
  }

  @override
  Widget build(BuildContext context) {
    final isStrong = stage == AvatarStage.strongTree;
    // Keep a dark slate backdrop for glowing line-art so it pops in Light mode too.
    final baseSurface =
        style == CompanionTreeStyle.lineArt ? const Color(0xFF0E1818) : surfaceColor;

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.10),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            accentColor.withValues(alpha: isStrong ? 0.24 : 0.14),
            baseSurface,
          ],
          radius: 0.85,
        ),
        border: Border.all(
          color: accentColor.withValues(alpha: isStrong ? 0.55 : 0.28),
          width: isStrong ? 1.8 : 1.2,
        ),
      ),
      child: ClipOval(
        child: Image.asset(
          assetForStage(stage, style: style),
          key: const Key('companion_avatar_image'),
          fit: BoxFit.contain,
          cacheWidth: 256,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, __, ___) => Icon(
            Icons.park_rounded,
            size: size * 0.5,
            color: accentColor,
          ),
        ),
      ),
    );
  }
}
