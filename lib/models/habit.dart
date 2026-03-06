import 'habit_rule.dart';

class Habit {
  final int id;
  final String name;
  final int sortOrder;
  final bool archived;
  final HabitRule rule;

  const Habit({
    required this.id,
    required this.name,
    required this.sortOrder,
    this.archived = false,
    this.rule = const HabitRule(),
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'sort_order': sortOrder,
        'archived': archived,
        'rule': rule.toMap(),
      };

  factory Habit.fromMap(Map<String, dynamic> map) {
    final ruleMap = map['rule'];
    return Habit(
      id: map['id'] as int,
      name: map['name'] as String,
      sortOrder: map['sort_order'] as int? ?? 0,
      archived: map['archived'] as bool? ?? false,
      rule: ruleMap != null
          ? HabitRule.fromMap(Map<String, dynamic>.from(ruleMap as Map))
          : const HabitRule(),
    );
  }

  Habit copyWith({
    int? id,
    String? name,
    int? sortOrder,
    bool? archived,
    HabitRule? rule,
  }) =>
      Habit(
        id: id ?? this.id,
        name: name ?? this.name,
        sortOrder: sortOrder ?? this.sortOrder,
        archived: archived ?? this.archived,
        rule: rule ?? this.rule,
      );
}
