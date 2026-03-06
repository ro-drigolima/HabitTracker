import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/habit.dart';
import '../utils/date_utils.dart' as app_date;
import '../widgets/add_quantity_dialog.dart';

class HabitDetailScreen extends StatefulWidget {
  final Habit habit;
  final Map<int, Set<String>> completions;
  final VoidCallback onDataChanged;

  const HabitDetailScreen({
    super.key,
    required this.habit,
    required this.completions,
    required this.onDataChanged,
  });

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  final _db = DatabaseHelper();
  DateTime _selectedMonth = DateTime.now();
  Map<String, num> _quantities = {};
  bool _isWeeklyChart = true; // toggle between weekly/monthly chart

  @override
  void initState() {
    super.initState();
    _loadQuantities();
  }

  Future<void> _loadQuantities() async {
    final q = await _db.getCompletionQuantitiesForHabit(widget.habit.id);
    setState(() => _quantities = q);
  }

  List<DateTime> get _chartDays {
    if (_isWeeklyChart) {
      return app_date.getWeekDays(app_date.getWeekStart(_selectedMonth));
    }
    return app_date.getMonthDays(_selectedMonth);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.habit.name),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildChartToggle(),
          _buildNavigationBar(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildBarChart(),
                  const SizedBox(height: 24),
                  _buildCalendarGrid(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: true, label: Text('Weekly')),
          ButtonSegment(value: false, label: Text('Monthly')),
        ],
        selected: {_isWeeklyChart},
        onSelectionChanged: (s) => setState(() => _isWeeklyChart = s.first),
      ),
    );
  }

  Widget _buildNavigationBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () => setState(() {
              _selectedMonth = _isWeeklyChart
                  ? _selectedMonth.subtract(const Duration(days: 7))
                  : DateTime(_selectedMonth.year, _selectedMonth.month - 1);
            }),
            icon: const Icon(Icons.chevron_left),
          ),
          Text(
            _isWeeklyChart
                ? '${app_date.formatDateDdMmYyyy(_chartDays.first)} – ${app_date.formatDateDdMmYyyy(_chartDays.last)}'
                : '${_selectedMonth.month}/${_selectedMonth.year}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          IconButton(
            onPressed: () => setState(() {
              _selectedMonth = _isWeeklyChart
                  ? _selectedMonth.add(const Duration(days: 7))
                  : DateTime(_selectedMonth.year, _selectedMonth.month + 1);
            }),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart() {
    final spots = <FlSpot>[];
    final maxY = (widget.habit.rule.hasQuantity
            ? (_quantities.values.isEmpty
                ? 1.0
                : (_quantities.values.map((e) => e.toDouble()).reduce((a, b) => a > b ? a : b) * 1.2).clamp(1.0, double.infinity))
            : 1.0)
        .toDouble();

    for (var i = 0; i < _chartDays.length; i++) {
      final date = _chartDays[i];
      final dateStr = app_date.toIsoDate(date);
      final q = _quantities[dateStr] ?? 0;
      spots.add(FlSpot(i.toDouble(), q.toDouble()));
    }

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          minY: 0,
          maxY: maxY,
          barGroups: spots
              .asMap()
              .entries
              .map((e) => BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: e.value.y,
                        color: const Color(0xFF4CAF50),
                        width: 16,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ],
                    showingTooltipIndicators: [0],
                  ))
              .toList(),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (v, meta) => Text(
                  v.toInt().toString(),
                  style: const TextStyle(
                    color: Color(0xFF9AA0A6),
                    fontSize: 10,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (v, meta) {
                  if (v.toInt() >= _chartDays.length) return const SizedBox();
                  final d = _chartDays[v.toInt()];
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${d.day}',
                      style: const TextStyle(
                        color: Color(0xFF9AA0A6),
                        fontSize: 10,
                      ),
                    ),
                  );
                },
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 1,
            getDrawingHorizontalLine: (_) => FlLine(
              color: const Color(0xFF3C4043).withOpacity(0.3),
              strokeWidth: 1,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final days = _chartDays;
    final weekdayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    // Pad month view: start from first weekday of first week
    final firstDay = days.isNotEmpty ? days.first : DateTime.now();
    final padStart = firstDay.weekday == 7 ? 0 : firstDay.weekday;
    final totalCells = padStart + days.length;
    final rows = (totalCells / 7).ceil();
    final cellCount = rows * 7;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _isWeeklyChart ? 'Week view' : 'Month view',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: 1.2,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
          ),
          itemCount: 7 + cellCount,
          itemBuilder: (context, i) {
            if (i < 7) {
              return Center(
                child: Text(
                  weekdayLabels[i],
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              );
            }
            final cellIndex = i - 7;
            if (cellIndex < padStart) return const SizedBox();
            final dayIndex = cellIndex - padStart;
            if (dayIndex >= days.length) return const SizedBox();
            final date = days[dayIndex];
            final dateStr = app_date.toIsoDate(date);
            final q = _quantities[dateStr] ?? 0;
            final isToday = app_date.isSameDay(date, DateTime.now());

            return GestureDetector(
              onTap: () => _onDayTap(date),
              child: Container(
                decoration: BoxDecoration(
                  color: q > 0 ? const Color(0xFF4CAF50).withOpacity(0.3) : null,
                  borderRadius: BorderRadius.circular(8),
                  border: isToday ? Border.all(color: const Color(0xFF4CAF50)) : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${date.day}',
                      style: TextStyle(
                        fontWeight: isToday ? FontWeight.bold : null,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    if (widget.habit.rule.hasQuantity && q > 0)
                      Text(
                        q == q.toInt() ? q.toInt().toString() : q.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF4CAF50),
                        ),
                      ),
                    if (!widget.habit.rule.hasQuantity && q > 0)
                      const Icon(Icons.check, size: 14, color: Color(0xFF4CAF50)),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _onDayTap(DateTime date) async {
    final dateStr = app_date.toIsoDate(date);
    if (widget.habit.rule.hasQuantity) {
      final current = _quantities[dateStr] ?? 0;
      final result = await _showAddQuantityDialog(current, date);
      if (result == null) return;
      await _db.setCompletionQuantity(widget.habit.id, dateStr, result);
    } else {
      await _db.toggleCompletion(widget.habit.id, dateStr);
    }
    await _loadQuantities();
    widget.onDataChanged();
    setState(() {});
  }

  Future<num?> _showAddQuantityDialog(num currentValue, DateTime date) async {
    return showDialog<num>(
      context: context,
      builder: (ctx) => AddQuantityDialog(
        habit: widget.habit,
        currentValue: currentValue,
        date: date,
      ),
    );
  }
}
