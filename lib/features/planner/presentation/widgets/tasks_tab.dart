import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../dashboard/presentation/providers/timer_provider.dart';
import '../../data/task_model.dart';
import '../providers/planner_providers.dart';
import 'task_card.dart';
import 'task_editor_sheet.dart';

class TasksTab extends ConsumerWidget {
  const TasksTab({super.key, this.onAddTask});

  final VoidCallback? onAddTask;

  Future<void> _editTask(
    BuildContext context,
    WidgetRef ref,
    StudyTask task,
  ) async {
    final uid = ref.read(authStateProvider).asData?.value?.uid;
    if (uid == null) return;

    final updated = await TaskEditorSheet.show(context, existingTask: task);
    if (updated == null) return;

    await ref.read(taskRepositoryProvider).updateTask(uid, updated);
    if (context.mounted) {
      AppSnackbar.showSuccess(context, 'Task updated.');
    }
  }

  Future<void> _deleteTask(
    BuildContext context,
    WidgetRef ref,
    StudyTask task,
  ) async {
    final uid = ref.read(authStateProvider).asData?.value?.uid;
    if (uid == null) return;

    final repo = ref.read(taskRepositoryProvider);
    await repo.deleteTask(uid, task.id);

    if (context.mounted) {
      AppSnackbar.showUndo(
        context,
        message: 'Task "${task.title}" deleted.',
        onUndo: () => repo.restoreTask(uid, task),
      );
    }
  }

  Future<void> _focusTask(
    BuildContext context,
    WidgetRef ref,
    StudyTask task,
  ) async {
    await ref.read(sessionTimerProvider.notifier).linkTask(
          taskId: task.id,
          taskTitle: task.title,
          subject: task.subject,
        );
    if (context.mounted) {
      context.go('/home');
      AppSnackbar.showInfo(
        context,
        'Timer linked to "${task.title}".',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(tasksStreamProvider);
    final statusFilter = ref.watch(taskStatusFilterProvider);
    final subjectFilter = ref.watch(taskSubjectFilterProvider);

    return tasksAsync.when(
      loading: () => const LoadingStateView(message: 'Loading your tasks...'),
      error: (_, _) => ErrorStateView(
        message: 'Could not load tasks right now.',
        onRetry: () => ref.invalidate(tasksStreamProvider),
      ),
      data: (allTasks) {
        final subjects = allTasks
            .map((task) => task.subject)
            .toSet()
            .toList(growable: false)
          ..sort();

        final filtered = allTasks.where((task) {
          final matchesStatus = switch (statusFilter) {
            TaskStatusFilter.all => true,
            TaskStatusFilter.pending => !task.isCompleted,
            TaskStatusFilter.completed => task.isCompleted,
          };
          final matchesSubject =
              subjectFilter == null || task.subject == subjectFilter;
          return matchesStatus && matchesSubject;
        }).toList(growable: false);

        return Column(
          children: <Widget>[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Row(
                children: <Widget>[
                  ChoiceChip(
                    label: const Text('All'),
                    selected: statusFilter == TaskStatusFilter.all,
                    onSelected: (_) => ref
                        .read(taskStatusFilterProvider.notifier)
                        .setFilter(TaskStatusFilter.all),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ChoiceChip(
                    label: const Text('Pending'),
                    selected: statusFilter == TaskStatusFilter.pending,
                    onSelected: (_) => ref
                        .read(taskStatusFilterProvider.notifier)
                        .setFilter(TaskStatusFilter.pending),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ChoiceChip(
                    label: const Text('Completed'),
                    selected: statusFilter == TaskStatusFilter.completed,
                    onSelected: (_) => ref
                        .read(taskStatusFilterProvider.notifier)
                        .setFilter(TaskStatusFilter.completed),
                  ),
                  if (subjects.length > 1) ...<Widget>[
                    const SizedBox(width: AppSpacing.md),
                    for (final subject in subjects) ...<Widget>[
                      FilterChip(
                        label: Text(subject),
                        selected: subjectFilter == subject,
                        onSelected: (selected) {
                          ref
                              .read(taskSubjectFilterProvider.notifier)
                              .setSubject(selected ? subject : null);
                        },
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                  ],
                ],
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? EmptyStateView(
                      icon: Icons.task_alt_rounded,
                      title: allTasks.isEmpty
                          ? 'No tasks yet'
                          : 'No matching tasks',
                      subtitle: allTasks.isEmpty
                          ? 'Add assignments, revisions, or exam prep to stay on track.'
                          : 'Try adjusting your status or subject filter.',
                      actionLabel: allTasks.isEmpty ? '+ Add Task' : null,
                      onAction: allTasks.isEmpty ? onAddTask : null,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        96,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final task = filtered[index];
                        return TaskCard(
                          task: task,
                          onToggleComplete: () {
                            final uid =
                                ref.read(authStateProvider).asData?.value?.uid;
                            if (uid == null) return;
                            ref.read(taskRepositoryProvider).toggleCompleted(
                                  uid,
                                  taskId: task.id,
                                  isCompleted: !task.isCompleted,
                                );
                          },
                          onFocus: () => _focusTask(context, ref, task),
                          onEdit: () => _editTask(context, ref, task),
                          onDelete: () => _deleteTask(context, ref, task),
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
