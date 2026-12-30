import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../planner/data/note_model.dart';
import '../../../planner/presentation/providers/planner_providers.dart';

/// Lightweight distraction-dump scratchpad usable as a slide-over panel on
/// desktop/web or inside a modal bottom sheet on mobile.
class FocusScratchpad extends ConsumerStatefulWidget {
  const FocusScratchpad({
    super.key,
    required this.subject,
    required this.controller,
    required this.focusNode,
    required this.onClose,
  });

  final String subject;
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onClose;

  @override
  ConsumerState<FocusScratchpad> createState() => _FocusScratchpadState();
}

class _FocusScratchpadState extends ConsumerState<FocusScratchpad> {
  bool _isSaving = false;

  Future<void> _saveAsNote() async {
    final text = widget.controller.text.trim();
    if (text.isEmpty || _isSaving) return;

    final uid = ref.read(authStateProvider).asData?.value?.uid;
    if (uid == null) {
      AppSnackbar.showError(context, 'Sign in to save notes.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final firstLine = text.split('\n').first.trim();
      final title = firstLine.length > 48
          ? '${firstLine.substring(0, 48)}...'
          : (firstLine.isNotEmpty
              ? firstLine
              : 'Focus Note · ${AppDateUtils.formatShortDate(DateTime.now())}');

      final note = StudyNote(
        id: '',
        title: title,
        content: text,
        subject: widget.subject,
        colorTag: 'teal',
      );
      await ref.read(noteRepositoryProvider).addNote(uid, note);
      if (!mounted) return;
      widget.controller.clear();
      AppSnackbar.showSuccess(context, 'Saved scratchpad to Notes.');
    } catch (_) {
      if (mounted) {
        AppSnackbar.showError(context, 'Could not save note. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(Icons.edit_note_rounded, size: 22, color: scheme.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Quick Scratchpad',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: IconButton(
                onPressed: widget.onClose,
                icon: const Icon(Icons.close_rounded, size: 20),
                tooltip: 'Close scratchpad',
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        Text(
          'Jot down distracting thoughts and save them as a note later.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            expands: true,
            maxLines: null,
            minLines: null,
            textAlignVertical: TextAlignVertical.top,
            decoration: const InputDecoration(
              hintText: 'Brain dump here...',
              alignLabelWithHint: true,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: _isSaving
                  ? null
                  : () {
                      widget.controller.clear();
                    },
              icon: const Icon(Icons.delete_outline_rounded, size: 17),
              label: const Text('Clear'),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton.icon(
                onPressed: _isSaving ? null : _saveAsNote,
                icon: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.bookmark_add_outlined, size: 18),
                label: Text(_isSaving ? 'Saving...' : 'Save as Note'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
