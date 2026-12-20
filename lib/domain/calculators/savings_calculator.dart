class SavingsEstimate {
  final double totalSaved;
  final double weeklyProjected;
  final double monthlyProjected;
  final double yearlyProjected;
  final String unitLabel;

  const SavingsEstimate({
    required this.totalSaved,
    required this.weeklyProjected,
    required this.monthlyProjected,
    required this.yearlyProjected,
    required this.unitLabel,
  });

  /// Formats [value] cleanly with the user's custom unit label (no fixed currency).
  String formatAmount(double value) {
    final rounded = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
    final label = unitLabel.trim();
    return label.isEmpty ? rounded : '$rounded $label';
  }
}

/// Pure Dart savings calculator using a user-entered custom unit label
/// (no fixed currency).
class SavingsCalculator {
  const SavingsCalculator._();

  static SavingsEstimate calculate({
    required Duration elapsed,
    required double dailyRate,
    required String unitLabel,
  }) {
    final safeRate = dailyRate.isNaN || dailyRate.isInfinite || dailyRate < 0 ? 0.0 : dailyRate;
    final safeSeconds = elapsed.isNegative ? 0 : elapsed.inSeconds;
    final exactDays = safeSeconds / Duration.secondsPerDay;

    return SavingsEstimate(
      totalSaved: exactDays * safeRate,
      weeklyProjected: safeRate * 7,
      monthlyProjected: safeRate * 30,
      yearlyProjected: safeRate * 365,
      unitLabel: unitLabel.trim(),
    );
  }
}
