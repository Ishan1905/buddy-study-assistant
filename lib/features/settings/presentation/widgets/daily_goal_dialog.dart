import 'package:flutter/material.dart';

import '../../../../core/utils/validators.dart';

class DailyGoalDialog extends StatefulWidget {
  const DailyGoalDialog({super.key, required this.initialMinutes});

  final int initialMinutes;

  static Future<int?> show(BuildContext context, int initialMinutes) {
    return showDialog<int>(
      context: context,
      builder: (_) => DailyGoalDialog(initialMinutes: initialMinutes),
    );
  }

  @override
  State<DailyGoalDialog> createState() => _DailyGoalDialogState();
}

class _DailyGoalDialogState extends State<DailyGoalDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.initialMinutes}');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Daily study goal'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          validator: AppValidators.positiveMinutes,
          decoration: const InputDecoration(
            labelText: 'Target minutes per day',
            helperText: 'Between 1 and 720 minutes (12 hours)',
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(int.parse(_controller.text.trim()));
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
