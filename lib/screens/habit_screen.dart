import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/habit.dart';
import '../models/habit_rule.dart';
import '../utils/date_utils.dart' as app_date;
import '../widgets/add_quantity_dialog.dart';
import 'habit_detail_screen.dart';

class HabitScreen extends StatefulWidget {
  const HabitScreen({super.key});

  @override
  State<HabitScreen> createState() => _HabitScreenState();
}

class _HabitScreenState extends State<HabitScreen> {
  final _db = DatabaseHelper();
  List<Habit> _habits = [];
  DateTime _selectedWeekStart = app_date.getWeekStart(DateTime.now());
  Map<int, Set<String>> _completions = {};
  Map<int, Map<String, num>> _quantities = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final habits = await _db.getHabits();
    final completions = <int, Set<String>>{};
    final quantities = <int, Map<String, num>>{};
    for (final h in habits) {
      completions[h.id] = await _db.getCompletionsForHabit(h.id);
      if (h.rule.hasQuantity) {
        quantities[h.id] = await _db.getCompletionQuantitiesForHabit(h.id);
      }
    }
    setState(() {
      _habits = habits;
      _completions = completions;
      _quantities = quantities;
    });
  }

  List<DateTime> get _weekDays => app_date.getWeekDays(_selectedWeekStart);

  Future<void> _toggleCompletion(Habit habit, DateTime date) async {
    final dateStr = app_date.toIsoDate(date);
    if (habit.rule.hasQuantity) {
      final current = _quantities[habit.id]?[dateStr] ?? 0;
      final addResult = await _showAddQuantityDialog(
        context: context,
        habit: habit,
        currentValue: current,
        date: date,
      );
      if (addResult == null) return;
      await _db.setCompletionQuantity(habit.id, dateStr, addResult);
      setState(() {
        _quantities[habit.id] ??= {};
        _quantities[habit.id]![dateStr] = addResult;
        if (addResult > 0) {
          _completions[habit.id] ??= {};
          _completions[habit.id]!.add(dateStr);
        } else {
          _completions[habit.id]?.remove(dateStr);
        }
      });
    } else {
      await _db.toggleCompletion(habit.id, dateStr);
      setState(() {
        _completions[habit.id] ??= {};
        if (_completions[habit.id]!.contains(dateStr)) {
          _completions[habit.id]!.remove(dateStr);
        } else {
          _completions[habit.id]!.add(dateStr);
        }
      });
    }
  }

  Future<num?> _showAddQuantityDialog({
    required BuildContext context,
    required Habit habit,
    required num currentValue,
    required DateTime date,
  }) async {
    return showDialog<num>(
      context: context,
      builder: (ctx) => AddQuantityDialog(
        habit: habit,
        currentValue: currentValue,
        date: date,
      ),
    );
  }

  Future<void> _addHabit() async {
    final result = await _showAddEditHabitDialog();
    if (result == null) return;

    await _db.insertHabit(
      Habit(id: 0, name: result.name, sortOrder: 0, rule: result.rule),
    );
    await _loadData();
  }

  Future<void> _editHabit(Habit habit) async {
    final result = await _showAddEditHabitDialog(
      initialName: habit.name,
      initialRule: habit.rule,
    );
    if (result == null) return;

    await _db.updateHabit(habit.copyWith(name: result.name, rule: result.rule));
    await _loadData();
  }

  Future<void> _archiveHabit(Habit habit) async {
    await _db.updateHabit(habit.copyWith(archived: true));
    await _loadData();
  }

  Future<void> _deleteHabit(Habit habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete habit'),
        content: Text(
          'Delete "${habit.name}"? This will also remove all completion records.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _db.deleteHabit(habit.id);
    await _loadData();
  }

  void _goToPreviousWeek() {
    setState(() {
      _selectedWeekStart = _selectedWeekStart.subtract(const Duration(days: 7));
    });
  }

  void _goToNextWeek() {
    setState(() {
      _selectedWeekStart = _selectedWeekStart.add(const Duration(days: 7));
    });
  }

  void _goToCurrentWeek() {
    setState(() {
      _selectedWeekStart = app_date.getWeekStart(DateTime.now());
    });
  }

  Future<({String name, HabitRule rule})?> _showAddEditHabitDialog({
    String? initialName,
    HabitRule? initialRule,
  }) async {
    return showDialog<({String name, HabitRule rule})>(
      context: context,
      builder: (ctx) => _HabitRuleDialog(
        initialName: initialName ?? '',
        initialRule: initialRule ?? const HabitRule(),
      ),
    );
  }

  void _openHabitDetail(Habit habit) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => HabitDetailScreen(
          habit: habit,
          completions: _completions,
          onDataChanged: _loadData,
        ),
      ),
    ).then((_) => _loadData());
  }

  static const _dayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  @override
  Widget build(BuildContext context) {
    final isCurrentWeek = app_date.isSameDay(
      _selectedWeekStart,
      app_date.getWeekStart(DateTime.now()),
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Week header (fixed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  bottom: BorderSide(
                    color: Theme.of(context).dividerColor,
                  ),
                ),
              ),
              child: Column(
                children: [
                  // Navigation row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: _goToPreviousWeek,
                        icon: const Icon(Icons.chevron_left),
                        tooltip: 'Previous week',
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: _goToCurrentWeek,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                isCurrentWeek
                                    ? 'This week'
                                    : '${app_date.formatDateDdMmYyyy(_weekDays.first)} – '
                                        '${app_date.formatDateDdMmYyyy(_weekDays.last)}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ),
                          if (!isCurrentWeek)
                            IconButton(
                              onPressed: _goToCurrentWeek,
                              icon: const Icon(Icons.today),
                              tooltip: 'Go to this week',
                              style: IconButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                              ),
                            ),
                        ],
                      ),
                      IconButton(
                        onPressed: _goToNextWeek,
                        icon: const Icon(Icons.chevron_right),
                        tooltip: 'Next week',
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Day headers
                  Row(
                    children: [
                      SizedBox(
                        width: 100,
                        child: Text(
                          '',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: List.generate(
                            7,
                            (i) => Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    _dayLabels[i],
                                    style:
                                        Theme.of(context).textTheme.labelSmall,
                                  ),
                                  Text(
                                    app_date.formatDateDdMmYyyy(_weekDays[i]),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          fontWeight: app_date.isSameDay(
                                                _weekDays[i],
                                                DateTime.now(),
                                              )
                                              ? FontWeight.bold
                                              : null,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Habit list
            Expanded(
              child: _habits.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 64,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No habits yet',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tap + to add your first habit',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: _habits.length,
                      itemBuilder: (context, index) {
                        final habit = _habits[index];
                        return _HabitRow(
                          habit: habit,
                          weekDays: _weekDays,
                          getQuantity: (date) {
                            final dateStr = app_date.toIsoDate(date);
                            return _quantities[habit.id]?[dateStr] ?? 0;
                          },
                          isCompleted: (date) {
                            final dateStr = app_date.toIsoDate(date);
                            return _completions[habit.id]?.contains(dateStr) ??
                                false;
                          },
                          onToggle: (date) => _toggleCompletion(habit, date),
                          onTapName: () => _openHabitDetail(habit),
                          onLongPress: () => _showHabitOptions(context, habit),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addHabit,
        tooltip: 'Add habit',
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showHabitOptions(BuildContext context, Habit habit) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(ctx);
                _editHabit(habit);
              },
            ),
            ListTile(
              leading: const Icon(Icons.archive),
              title: const Text('Archive'),
              onTap: () {
                Navigator.pop(ctx);
                _archiveHabit(habit);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Delete', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                _deleteHabit(habit);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitRow extends StatelessWidget {
  final Habit habit;
  final List<DateTime> weekDays;
  final num Function(DateTime date) getQuantity;
  final bool Function(DateTime date) isCompleted;
  final void Function(DateTime date) onToggle;
  final VoidCallback onTapName;
  final VoidCallback onLongPress;

  const _HabitRow({
    required this.habit,
    required this.weekDays,
    required this.getQuantity,
    required this.isCompleted,
    required this.onToggle,
    required this.onTapName,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 100,
              child: GestureDetector(
                onTap: onTapName,
                onLongPress: onLongPress,
                child: Text(
                  habit.name,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        decoration: TextDecoration.underline,
                        decorationColor: Theme.of(context).colorScheme.primary,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            Expanded(
              child: Row(
                children: weekDays.map((date) {
                  final completed = isCompleted(date);
                  final q = getQuantity(date);
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => onToggle(date),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: habit.rule.hasQuantity
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    q > 0 ? Icons.check_circle : Icons.radio_button_unchecked,
                                    size: 24,
                                    color: q > 0
                                        ? const Color(0xFF4CAF50)
                                        : Theme.of(context).colorScheme.outline,
                                  ),
                                  if (q > 0)
                                    Text(
                                      _formatQuantity(q),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: Color(0xFF4CAF50),
                                      ),
                                    ),
                                ],
                              )
                            : Icon(
                                completed ? Icons.check_circle : Icons.radio_button_unchecked,
                                size: 28,
                                color: completed
                                    ? const Color(0xFF4CAF50)
                                    : Theme.of(context).colorScheme.outline,
                              ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatQuantity(num q) {
    return q == q.toInt() ? q.toInt().toString() : q.toStringAsFixed(1);
  }
}

/// Dialog for adding/editing habit with rule configuration
class _HabitRuleDialog extends StatefulWidget {
  final String initialName;
  final HabitRule initialRule;

  const _HabitRuleDialog({
    required this.initialName,
    required this.initialRule,
  });

  @override
  State<_HabitRuleDialog> createState() => _HabitRuleDialogState();
}

class _HabitRuleDialogState extends State<_HabitRuleDialog> {
  late TextEditingController _nameController;
  late String _successType;
  late TextEditingController _targetController;
  late TextEditingController _unitController;
  late TextEditingController _daysPerWeekController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _successType = widget.initialRule.successType;
    _targetController = TextEditingController(
      text: widget.initialRule.targetValue.toInt().toString(),
    );
    _unitController = TextEditingController(text: widget.initialRule.unit);
    _daysPerWeekController = TextEditingController(
      text: widget.initialRule.daysPerWeek?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    _daysPerWeekController.dispose();
    super.dispose();
  }

  HabitRule get _rule {
    final target = num.tryParse(_targetController.text) ?? 1;
    final daysPerWeek = int.tryParse(_daysPerWeekController.text);
    return HabitRule(
      successType: _successType,
      targetValue: target,
      unit: _unitController.text.trim(),
      daysPerWeek: daysPerWeek,
    );
  }

  Widget _ruleChip(String label, String value, IconData icon) {
    final selected = _successType == value;
    return FilterChip(
      label: Text(label),
      avatar: Icon(icon, size: 16, color: selected ? Colors.white : null),
      selected: selected,
      onSelected: (_) => setState(() => _successType = value),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initialName.isEmpty ? 'New habit' : 'Edit habit'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Habit name',
                hintText: 'e.g. Workout, Drink water',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Text('Success rule', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                _ruleChip('Yes/No', 'daily_check', Icons.check),
                _ruleChip('Daily', 'daily_target', Icons.today),
                _ruleChip('Weekly', 'weekly_target', Icons.date_range),
                _ruleChip('X days/week', 'daily_target_weekly_days', Icons.calendar_month),
              ],
            ),
            if (_successType != 'daily_check') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _targetController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: _successType == 'weekly_target' ? 'Times/week' : 'Target',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _unitController,
                      decoration: const InputDecoration(
                        labelText: 'Unit',
                        hintText: 'times, pills, L',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              if (_successType == 'daily_target_weekly_days') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _daysPerWeekController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'At least X days per week',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameController.text.trim();
            if (name.isEmpty) return;
            Navigator.pop(context, (name: name, rule: _rule));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
