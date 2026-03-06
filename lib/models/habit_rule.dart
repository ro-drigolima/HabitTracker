/// Defines when a habit is considered "successful"
class HabitRule {
  /// daily_check: yes/no (e.g. brush teeth everyday)
  /// daily_target: X units per day (e.g. 2 pills/day)
  /// weekly_target: X times per week (e.g. 3 workouts/week)
  /// daily_target_weekly_days: X units/day, at least Y days/week (e.g. 2L water, 5 days)
  final String successType;
  final num targetValue;
  final String unit;
  final int? daysPerWeek;

  const HabitRule({
    this.successType = 'daily_check',
    this.targetValue = 1,
    this.unit = '',
    this.daysPerWeek,
  });

  bool get hasQuantity => successType != 'daily_check';
  bool get isYesNo => successType == 'daily_check';

  Map<String, dynamic> toMap() => {
        'success_type': successType,
        'target_value': targetValue,
        'unit': unit,
        'days_per_week': daysPerWeek,
      };

  factory HabitRule.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const HabitRule();
    return HabitRule(
      successType: map['success_type'] as String? ?? 'daily_check',
      targetValue: (map['target_value'] as num?)?.toDouble() ?? 1,
      unit: map['unit'] as String? ?? '',
      daysPerWeek: map['days_per_week'] as int?,
    );
  }

  HabitRule copyWith({
    String? successType,
    num? targetValue,
    String? unit,
    int? daysPerWeek,
  }) =>
      HabitRule(
        successType: successType ?? this.successType,
        targetValue: targetValue ?? this.targetValue,
        unit: unit ?? this.unit,
        daysPerWeek: daysPerWeek ?? this.daysPerWeek,
      );
}
