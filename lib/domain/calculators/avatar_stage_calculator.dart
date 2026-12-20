import '../entities/v3_entities.dart';

class AvatarProgress {
  final AvatarStage stage;
  final int stageIndex; // 0..4
  final int lifetimePoints;
  final int? nextStageThreshold;
  final double progressToNext; // 0.0..1.0

  const AvatarProgress({
    required this.stage,
    required this.stageIndex,
    required this.lifetimePoints,
    required this.nextStageThreshold,
    required this.progressToNext,
  });
}

/// Pure Dart calculator for the 5-stage companion avatar:
/// Seed -> Sprout -> Sapling -> Young Tree -> Strong Tree.
///
/// Driven strictly by monotonic lifetime positive points (completed tasks +
/// clean days), so the avatar NEVER regresses on missed tasks or lapses.
class AvatarStageCalculator {
  const AvatarStageCalculator._();

  static const List<int> stageThresholds = [0, 5, 20, 50, 100];

  static AvatarProgress evaluate(int lifetimePositivePoints) {
    final points = lifetimePositivePoints < 0 ? 0 : lifetimePositivePoints;

    var idx = 0;
    for (var i = stageThresholds.length - 1; i >= 0; i--) {
      if (points >= stageThresholds[i]) {
        idx = i;
        break;
      }
    }

    final stage = AvatarStage.values[idx];
    if (idx == AvatarStage.values.length - 1) {
      return AvatarProgress(
        stage: stage,
        stageIndex: idx,
        lifetimePoints: points,
        nextStageThreshold: null,
        progressToNext: 1.0,
      );
    }

    final floor = stageThresholds[idx];
    final ceil = stageThresholds[idx + 1];
    final ratio = ((points - floor) / (ceil - floor)).clamp(0.0, 1.0);

    return AvatarProgress(
      stage: stage,
      stageIndex: idx,
      lifetimePoints: points,
      nextStageThreshold: ceil,
      progressToNext: ratio,
    );
  }
}
