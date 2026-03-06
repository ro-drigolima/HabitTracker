import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../models/habit.dart';

class DatabaseHelper {
  static const _habitsBox = 'habits';
  static const _completionsBox = 'completions';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<String>(_habitsBox);
    await Hive.openBox<String>(_completionsBox);
  }

  Box<String> get _habits => Hive.box<String>(_habitsBox);
  Box<String> get _completions => Hive.box<String>(_completionsBox);

  static String _completionKey(int habitId, String date) => '${habitId}_$date';

  // --- Habits CRUD ---

  Future<int> insertHabit(Habit habit) async {
    final sortOrder = await getNextSortOrder();
    final id = DateTime.now().millisecondsSinceEpoch;
    final newHabit = habit.copyWith(id: id, sortOrder: sortOrder);
    await _habits.put(id.toString(), jsonEncode(newHabit.toMap()));
    return id;
  }

  Future<List<Habit>> getHabits({bool includeArchived = false}) async {
    final list = _habits.values
        .map((j) =>
            Habit.fromMap(Map<String, dynamic>.from(jsonDecode(j) as Map)))
        .where((h) => includeArchived || !h.archived)
        .toList();
    list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  Future<int> updateHabit(Habit habit) async {
    await _habits.put(habit.id.toString(), jsonEncode(habit.toMap()));
    return habit.id;
  }

  Future<int> deleteHabit(int id) async {
    final keysToRemove =
        _completions.keys.where((k) => k.toString().startsWith('${id}_')).toList();
    for (final k in keysToRemove) {
      await _completions.delete(k);
    }
    await _habits.delete(id.toString());
    return id;
  }

  Future<int> getNextSortOrder() async {
    final list = await getHabits(includeArchived: true);
    if (list.isEmpty) return 0;
    return list.map((h) => h.sortOrder).reduce((a, b) => a > b ? a : b) + 1;
  }

  // --- Completions (quantity support) ---

  Future<void> toggleCompletion(int habitId, String date) async {
    final key = _completionKey(habitId, date);
    if (_completions.containsKey(key)) {
      await _completions.delete(key);
    } else {
      await _completions.put(key, '1');
    }
  }

  Future<void> setCompletionQuantity(int habitId, String date, num quantity) async {
    final key = _completionKey(habitId, date);
    if (quantity <= 0) {
      await _completions.delete(key);
    } else {
      await _completions.put(key, quantity.toString());
    }
  }

  Future<num> getCompletionQuantity(int habitId, String date) async {
    final key = _completionKey(habitId, date);
    final v = _completions.get(key);
    if (v == null) return 0;
    return num.tryParse(v) ?? 1;
  }

  Future<bool> isCompleted(int habitId, String date) async {
    return (await getCompletionQuantity(habitId, date)) > 0;
  }

  Future<Set<String>> getCompletionsForHabit(int habitId) async {
    final prefix = '${habitId}_';
    return _completions.keys
        .where((k) => k.toString().startsWith(prefix))
        .map((k) => k.toString().substring(prefix.length))
        .toSet();
  }

  /// Returns map of date -> quantity for a habit
  Future<Map<String, num>> getCompletionQuantitiesForHabit(int habitId) async {
    final prefix = '${habitId}_';
    final result = <String, num>{};
    for (final k in _completions.keys) {
      final keyStr = k.toString();
      if (keyStr.startsWith(prefix)) {
        final date = keyStr.substring(prefix.length);
        final v = _completions.get(k);
        result[date] = v != null ? (num.tryParse(v) ?? 1) : 0;
      }
    }
    return result;
  }
}
