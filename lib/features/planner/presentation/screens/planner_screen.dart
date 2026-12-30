import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/planner_providers.dart';
import '../widgets/note_editor_sheet.dart';
import '../widgets/notes_tab.dart';
import '../widgets/task_editor_sheet.dart';
import '../widgets/tasks_tab.dart';

/// Segmented/tabbed Tasks & Notes screen with live Firestore sync.
class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  int _selectedSegment = 0;

  Future<void> _onAddPressed() async {
    final uid = ref.read(authStateProvider).asData?.value?.uid;
    if (uid == null) return;

    if (_selectedSegment == 0) {
      final task = await TaskEditorSheet.show(context);
      if (task == null) return;
      await ref.read(taskRepositoryProvider).addTask(uid, task);
      if (mounted) AppSnackbar.showSuccess(context, 'Task added.');
    } else {
      final note = await NoteEditorSheet.show(context);
      if (note == null) return;
      await ref.read(noteRepositoryProvider).addNote(uid, note);
      if (mounted) AppSnackbar.showSuccess(context, 'Note saved.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide =
        MediaQuery.sizeOf(context).width >= AppSpacing.wideBreakpoint;
    final hasTasks =
        ref.watch(tasksStreamProvider).asData?.value.isNotEmpty ?? false;
    final hasNotes =
        ref.watch(notesStreamProvider).asData?.value.isNotEmpty ?? false;
    final hasActiveItems = _selectedSegment == 0 ? hasTasks : hasNotes;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks & Notes'),
        actions: <Widget>[
          if (isWide)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.lg),
              child: FilledButton.icon(
                onPressed: _onAddPressed,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(_selectedSegment == 0 ? 'Add Task' : 'Add Note'),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<int>(
                          showSelectedIcon: false,
                          segments: const <ButtonSegment<int>>[
                            ButtonSegment<int>(
                              value: 0,
                              icon: Icon(Icons.checklist_rounded, size: 18),
                              label: Text('Tasks'),
                            ),
                            ButtonSegment<int>(
                              value: 1,
                              icon: Icon(
                                Icons.sticky_note_2_outlined,
                                size: 18,
                              ),
                              label: Text('Notes'),
                            ),
                          ],
                          selected: <int>{_selectedSegment},
                          onSelectionChanged: (selection) {
                            setState(() => _selectedSegment = selection.first);
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: AppSpacing.animNormal,
                    child: _selectedSegment == 0
                        ? TasksTab(
                            key: const ValueKey<String>('tasks_tab'),
                            onAddTask: _onAddPressed,
                          )
                        : NotesTab(
                            key: const ValueKey<String>('notes_tab'),
                            onAddNote: _onAddPressed,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: (isWide || !hasActiveItems)
          ? null
          : FloatingActionButton.extended(
              onPressed: _onAddPressed,
              icon: const Icon(Icons.add_rounded),
              label: Text(_selectedSegment == 0 ? 'Add Task' : 'New Note'),
            ),
    );
  }
}
