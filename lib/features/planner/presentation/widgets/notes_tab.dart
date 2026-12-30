import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/note_model.dart';
import '../providers/planner_providers.dart';
import 'note_card.dart';
import 'note_editor_sheet.dart';

class NotesTab extends ConsumerWidget {
  const NotesTab({super.key, this.onAddNote});

  final VoidCallback? onAddNote;

  Future<void> _editNote(
    BuildContext context,
    WidgetRef ref,
    StudyNote note,
  ) async {
    final uid = ref.read(authStateProvider).asData?.value?.uid;
    if (uid == null) return;

    final updated = await NoteEditorSheet.show(context, existingNote: note);
    if (updated == null) return;

    await ref.read(noteRepositoryProvider).updateNote(uid, updated);
    if (context.mounted) {
      AppSnackbar.showSuccess(context, 'Note updated.');
    }
  }

  Future<void> _deleteNote(
    BuildContext context,
    WidgetRef ref,
    StudyNote note,
  ) async {
    final uid = ref.read(authStateProvider).asData?.value?.uid;
    if (uid == null) return;

    final repo = ref.read(noteRepositoryProvider);
    await repo.deleteNote(uid, note.id);

    if (context.mounted) {
      AppSnackbar.showUndo(
        context,
        message: 'Note "${note.title}" deleted.',
        onUndo: () => repo.restoreNote(uid, note),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesAsync = ref.watch(notesStreamProvider);
    final query = ref.watch(noteSearchQueryProvider).trim().toLowerCase();

    return notesAsync.when(
      loading: () => const LoadingStateView(message: 'Loading your notes...'),
      error: (_, _) => ErrorStateView(
        message: 'Could not load notes right now.',
        onRetry: () => ref.invalidate(notesStreamProvider),
      ),
      data: (allNotes) {
        final filtered = query.isEmpty
            ? allNotes
            : allNotes
                .where(
                  (note) =>
                      note.title.toLowerCase().contains(query) ||
                      note.content.toLowerCase().contains(query) ||
                      note.subject.toLowerCase().contains(query),
                )
                .toList(growable: false);

        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: TextField(
                onChanged: (value) =>
                    ref.read(noteSearchQueryProvider.notifier).setQuery(value),
                decoration: const InputDecoration(
                  hintText: 'Search notes by title, subject, or content...',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? EmptyStateView(
                      icon: Icons.sticky_note_2_outlined,
                      title: allNotes.isEmpty
                          ? 'No notes yet'
                          : 'No matching notes',
                      subtitle: allNotes.isEmpty
                          ? 'Capture lecture summaries, formulas, and revision notes.'
                          : 'Try a different search keyword.',
                      actionLabel: allNotes.isEmpty ? '+ Add Note' : null,
                      onAction: allNotes.isEmpty ? onAddNote : null,
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 820
                            ? 3
                            : (constraints.maxWidth >= 520 ? 2 : 1);
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.sm,
                            AppSpacing.lg,
                            96,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: columns,
                            mainAxisSpacing: AppSpacing.md,
                            crossAxisSpacing: AppSpacing.md,
                            childAspectRatio: columns == 1 ? 2.0 : 1.05,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final note = filtered[index];
                            return NoteCard(
                              note: note,
                              onTap: () => _editNote(context, ref, note),
                              onDelete: () => _deleteNote(context, ref, note),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
