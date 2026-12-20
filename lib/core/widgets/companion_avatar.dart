import 'package:flutter/material.dart';
import '../../domain/entities/v3_entities.dart';

/// 5-stage Companion Tree Avatar using MIT-licensed Microsoft Fluent 3D
/// botanical illustrations (`assets/companion/stage_*.png`).
/// Seed -> Sprout -> Sapling -> Young Tree -> Strong Tree; never regresses.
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

  static String assetForStage(AvatarStage stage) => switch (stage) {
        AvatarStage.seed => 'assets/companion/stage_1_seed.png',
        AvatarStage.sprout => 'assets/companion/stage_2_sprout.png',
        AvatarStage.sapling => 'assets/companion/stage_3_sapling.png',
        AvatarStage.youngTree => 'assets/companion/stage_4_young_tree.png',
        AvatarStage.strongTree => 'assets/companion/stage_5_strong_tree.png',
      };

  @override
  Widget build(BuildContext context) {
    final isStrong = stage == AvatarStage.strongTree;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.12),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            accentColor.withValues(alpha: isStrong ? 0.24 : 0.14),
            surfaceColor,
          ],
          radius: 0.85,
        ),
        border: Border.all(
          color: accentColor.withValues(alpha: isStrong ? 0.55 : 0.28),
          width: isStrong ? 1.8 : 1.2,
        ),
      ),
      child: Image.asset(
        assetForStage(stage),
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
    );
  }
}
