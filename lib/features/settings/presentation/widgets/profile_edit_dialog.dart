import 'package:flutter/material.dart';

import '../../../../core/utils/validators.dart';

class ProfileEditDialog extends StatefulWidget {
  const ProfileEditDialog({super.key, required this.initialName});

  final String initialName;

  static Future<String?> show(BuildContext context, String initialName) {
    return showDialog<String>(
      context: context,
      builder: (_) => ProfileEditDialog(initialName: initialName),
    );
  }

  @override
  State<ProfileEditDialog> createState() => _ProfileEditDialogState();
}

class _ProfileEditDialogState extends State<ProfileEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit display name'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          validator: (value) =>
              AppValidators.requiredField(value, fieldName: 'Display name'),
          decoration: const InputDecoration(
            labelText: 'Display name',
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
              Navigator.of(context).pop(_controller.text.trim());
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
