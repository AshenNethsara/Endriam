import 'package:intl/intl.dart';

/// User-configured savings unit (e.g., LKR 500/day, hrs 2/day, kcal 400/day).
class SavingsUnitConfig {
  final String id;
  final String unitLabel;
  final double dailyRate;

  const SavingsUnitConfig({
    required this.id,
    required this.unitLabel,
    required this.dailyRate,
  });

  SavingsUnitConfig copyWith({
    String? id,
    String? unitLabel,
    double? dailyRate,
  }) =>
      SavingsUnitConfig(
        id: id ?? this.id,
        unitLabel: unitLabel ?? this.unitLabel,
        dailyRate: dailyRate ?? this.dailyRate,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'unitLabel': unitLabel,
        'dailyRate': dailyRate,
      };

  factory SavingsUnitConfig.fromJson(Map<String, dynamic> m) => SavingsUnitConfig(
        id: (m['id'] ?? '').toString(),
        unitLabel: (m['unitLabel'] ?? '').toString(),
        dailyRate: ((m['dailyRate'] as num?)?.toDouble() ?? 0.0),
      );
}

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

  static final NumberFormat _intFmt = NumberFormat('#,##0');
  static final NumberFormat _decFmt = NumberFormat('#,##0.00');

  /// Formats [value] cleanly with thousands separators and the user's custom unit label.
  String formatAmount(double value) {
    final safe = value.isNaN || value.isInfinite ? 0.0 : value;
    final rounded = safe == safe.roundToDouble()
        ? _intFmt.format(safe.round())
        : _decFmt.format(safe);
    final label = unitLabel.trim();
    return label.isEmpty ? rounded : '$rounded $label';
  }
}

/// Pure Dart savings calculator using user-entered custom unit labels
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
