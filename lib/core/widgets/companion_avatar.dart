import 'package:flutter/material.dart';
import '../../data/models/models.dart';
import '../../domain/entities/v3_entities.dart';

/// 5-stage Companion Tree Avatar with 3 user-selectable visual styles:
/// Flat Modern, Clean Line-Art (zero glow), and Low-Poly Geometric.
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
    this.size = 124,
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
    final isLight = Theme.of(context).brightness == Brightness.light;
    Widget img = Image.asset(
      assetForStage(stage, style: style),
      key: const Key('companion_avatar_image'),
      width: size,
      height: size,
      fit: BoxFit.contain,
      cacheWidth: 256,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => Icon(
        Icons.park_rounded,
        size: size * 0.55,
        color: accentColor,
      ),
    );

    // Keep crisp contrast for Line Art in Light mode without any dark circular backing blob.
    if (style == CompanionTreeStyle.lineArt && isLight) {
      img = ColorFiltered(
        colorFilter: const ColorFilter.mode(Color(0xFF14532D), BlendMode.srcIn),
        child: img,
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Center(child: img),
    );
  }
}
