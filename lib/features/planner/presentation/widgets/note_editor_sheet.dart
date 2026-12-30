import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../data/note_model.dart';

/// Modal bottom sheet to create or edit a [StudyNote].
class NoteEditorSheet extends StatefulWidget {
  const NoteEditorSheet({super.key, this.existingNote});

  final StudyNote? existingNote;

  static Future<StudyNote?> show(
    BuildContext context, {
    StudyNote? existingNote,
  }) {
    return showModalBottomSheet<StudyNote>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => NoteEditorSheet(existingNote: existingNote),
    );
  }

  @override
  State<NoteEditorSheet> createState() => _NoteEditorSheetState();
}

class _NoteEditorSheetState extends State<NoteEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late String _subject;
  late String _colorTag;

  bool get _isEditing => widget.existingNote != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingNote;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _contentController = TextEditingController(text: existing?.content ?? '');
    _subject = existing?.subject ?? AppConstants.defaultSubjects.first;
    _colorTag = existing?.colorTag ?? 'indigo';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final note = (widget.existingNote ??
            const StudyNote(id: '', title: '', content: ''))
        .copyWith(
      title: _titleController.text.trim(),
      content: _contentController.text.trim(),
      subject: _subject,
      colorTag: _colorTag,
    );
    Navigator.of(context).pop(note);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final subjects = <String>{...AppConstants.defaultSubjects, _subject}
        .toList(growable: false);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        bottomInset + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                _isEditing ? 'Edit Note' : 'New Note',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _titleController,
                autofocus: !_isEditing,
                textCapitalization: TextCapitalization.sentences,
                validator: (value) =>
                    AppValidators.requiredField(value, fieldName: 'Title'),
                decoration: const InputDecoration(
                  labelText: 'Note title',
                  hintText: 'e.g., Dijkstra vs Bellman-Ford',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: _subject,
                decoration: const InputDecoration(labelText: 'Subject'),
                items: subjects
                    .map(
                      (subject) => DropdownMenuItem<String>(
                        value: subject,
                        child: Text(subject, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (value) {
                  if (value != null) setState(() => _subject = value);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _contentController,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                validator: (value) =>
                    AppValidators.requiredField(value, fieldName: 'Content'),
                decoration: const InputDecoration(
                  labelText: 'Content',
                  hintText: 'Write summaries, formulas, or key takeaways...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Color tag',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: AppColors.noteTags.entries.map((entry) {
                  final selected = _colorTag == entry.key;
                  return InkWell(
                    onTap: () => setState(() => _colorTag = entry.key),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: entry.value,
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(
                                color: theme.colorScheme.onSurface,
                                width: 2.5,
                              )
                            : null,
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppPrimaryButton(
                label: _isEditing ? 'Save Changes' : 'Save Note',
                icon: Icons.check_rounded,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
