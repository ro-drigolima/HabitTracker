import 'package:flutter/material.dart';

import '../models/habit.dart';

class AddQuantityDialog extends StatefulWidget {
  final Habit habit;
  final num currentValue;
  final DateTime date;

  const AddQuantityDialog({
    super.key,
    required this.habit,
    required this.currentValue,
    required this.date,
  });

  @override
  State<AddQuantityDialog> createState() => _AddQuantityDialogState();
}

class _AddQuantityDialogState extends State<AddQuantityDialog> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unit = widget.habit.rule.unit.isNotEmpty ? widget.habit.rule.unit : '';

    return AlertDialog(
      title: Text('Log ${widget.habit.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.currentValue > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Current: ${_formatQty(widget.currentValue)} $unit',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
          TextField(
            controller: _controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Amount to add',
              hintText: unit.isEmpty ? 'e.g. 1' : 'e.g. 0.2',
              suffixText: unit.isNotEmpty ? unit : null,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        if (widget.currentValue > 0)
          TextButton(
            onPressed: () => Navigator.pop(context, 0.0),
            child: const Text('Clear'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }

  void _submit() {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      Navigator.pop(context);
      return;
    }
    final toAdd = num.tryParse(raw.replaceAll(',', '.')) ?? 0;
    if (toAdd <= 0) {
      Navigator.pop(context);
      return;
    }
    Navigator.pop(context, widget.currentValue + toAdd);
  }

  String _formatQty(num q) => q == q.toInt() ? q.toInt().toString() : q.toStringAsFixed(2);
}
