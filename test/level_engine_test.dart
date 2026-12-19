import 'package:endriam/core/gamification/level_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('6-Tier non-linear XP curve scales monotonically', () {
    expect(LevelEngine.xpNeededForLevel(1), 100);
    expect(LevelEngine.xpNeededForLevel(10), greaterThan(LevelEngine.xpNeededForLevel(5)));
    expect(LevelEngine.tierForLevel(1), 1);
    expect(LevelEngine.tierForLevel(10), 3);
    expect(LevelEngine.tierForLevel(50), 6);
  });

  test('Red-Task awards +50% XP when overdue and enabled', () {
    final xp = LevelEngine.computeHabitXp(
      baseXp: 20,
      overdueDays: 2,
      redTaskEnabled: true,
      rewardMode: RewardMode.predictable,
      currentStreak: 3,
    );
    expect(xp, 30);
  });

  test('applyXp levels up cleanly with carry-over XP', () {
    final res = LevelEngine.applyXp(currentLevel: 1, currentXp: 80, deltaXp: 50);
    expect(res.level, 2);
    expect(res.xp, 30);
    expect(res.leveledUp, isTrue);
  });
}
