import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../planner/data/task_model.dart';
import '../../../planner/presentation/providers/planner_providers.dart';
import '../../data/study_session_model.dart';
import '../providers/pomodoro_bell_provider.dart';
import '../providers/timer_provider.dart';

/// Embedded Stopwatch / Pomodoro (25/5 focus) timer card with compact mode
/// toggle, animated circular progress ring, primary CTA immediately visible
/// below the ring, and subject & pending-task selectors.
class SessionTimerCard extends ConsumerWidget {
  const SessionTimerCard({super.key});

  Future<void> _handleStopAndSave(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final notifier = ref.read(sessionTimerProvider.notifier);
    final elapsed = notifier.currentElapsedSeconds();

    if (elapsed < AppConstants.minimumValidSessionSeconds) {
      final shouldDiscard = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Session too short'),
          content: Text(
            'Sessions under ${AppConstants.minimumValidSessionSeconds} seconds '
            'are not saved. Would you like to discard this session or continue focusing?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Continue'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      if (shouldDiscard == true) {
        await notifier.discard();
        if (context.mounted) {
          AppSnackbar.showInfo(context, 'Short session discarded.');
        }
      }
      return;
    }

    try {
      final saved = await notifier.stopAndSave();
      if (saved != null && context.mounted) {
        AppSnackbar.showSuccess(
          context,
          'Saved ${DurationFormatter.formatCompact(saved.durationSeconds)} of ${saved.subject}.',
        );
      }
    } catch (_) {
      if (context.mounted) {
        AppSnackbar.showError(
          context,
          'Could not save session. Your timer is paused safely—please retry.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final timer = ref.watch(sessionTimerProvider);
    final notifier = ref.read(sessionTimerProvider.notifier);
    final now = ref.watch(timerNowProvider).asData?.value ?? DateTime.now();

    // Activate Pomodoro bell watcher and notify the user once when 25m completes.
    ref.listen<DateTime?>(pomodoroBellProvider, (previous, next) {
      if (next != null && next != previous && context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 8),
            content: const Row(
              children: <Widget>[
                Icon(Icons.notifications_active_rounded, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Focus session complete! Time for a 5-min break.',
                  ),
                ),
              ],
            ),
            action: SnackBarAction(
              label: 'SAVE',
              onPressed: () => _handleStopAndSave(context, ref),
            ),
          ),
        );
      }
    });

    final displaySeconds = timer.displaySecondsAt(now);
    final progress = timer.progressAt(now);
    final isPomodoroDone = timer.isPomodoroCompleteAt(now);

    final pendingTasks = (ref.watch(tasksStreamProvider).asData?.value ??
            const <StudyTask>[])
        .where((task) => !task.isCompleted)
        .toList(growable: false);

    final subjectOptions = <String>{
      ...AppConstants.defaultSubjects,
      timer.subject,
    }.toList(growable: false);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Study Session Timer',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      timer.mode == StudyTimerMode.pomodoro
                          ? '25 min focus · 5 min break'
                          : 'Drift-free stopwatch',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (timer.isActive) ...<Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: (timer.isRunning ? scheme.secondary : scheme.tertiary)
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        timer.isRunning
                            ? Icons.circle
                            : Icons.pause_circle_filled_rounded,
                        size: timer.isRunning ? 8 : 13,
                        color: timer.isRunning
                            ? scheme.secondary
                            : scheme.tertiary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        timer.isRunning ? 'Live' : 'Paused',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: timer.isRunning
                              ? scheme.secondary
                              : scheme.tertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: TextButton.icon(
                  onPressed: () => context.push('/focus'),
                  icon: const Icon(Icons.fullscreen_rounded, size: 18),
                  label: const Text('Focus Mode'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 2,
                      vertical: 6,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<StudyTimerMode>(
                  showSelectedIcon: false,
                  segments: const <ButtonSegment<StudyTimerMode>>[
                    ButtonSegment<StudyTimerMode>(
                      value: StudyTimerMode.stopwatch,
                      icon: Icon(Icons.timer_outlined, size: 17),
                      label: Text('Stopwatch'),
                    ),
                    ButtonSegment<StudyTimerMode>(
                      value: StudyTimerMode.pomodoro,
                      icon: Icon(Icons.hourglass_top_rounded, size: 17),
                      label: Text('Pomodoro'),
                    ),
                  ],
                  selected: <StudyTimerMode>{timer.mode},
                  onSelectionChanged: timer.isActive
                      ? null
                      : (selection) => notifier.setMode(selection.first),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Center(
            child: SizedBox(
              width: 196,
              height: 196,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  SizedBox(
                    width: 196,
                    height: 196,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: progress),
                      duration: const Duration(milliseconds: 350),
                      builder: (context, value, _) {
                        return CircularProgressIndicator(
                          value: value,
                          strokeWidth: 10,
                          strokeCap: StrokeCap.round,
                          backgroundColor: scheme.surfaceContainerHighest,
                          color: isPomodoroDone
                              ? scheme.secondary
                              : scheme.primary,
                        );
                      },
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        DurationFormatter.formatClock(displaySeconds),
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isPomodoroDone ? 'Focus complete!' : timer.subject,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isPomodoroDone
                              ? scheme.secondary
                              : scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          // Primary controls directly below the ring for instant above-the-fold access.
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: timer.isSaving
                      ? null
                      : () {
                          if (timer.isRunning) {
                            notifier.pause();
                          } else {
                            notifier.startOrResume();
                          }
                        },
                  icon: Icon(
                    timer.isRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                  label: Text(
                    timer.isRunning
                        ? 'Pause'
                        : (timer.isPaused ? 'Resume' : 'Start Focus'),
                  ),
                ),
              ),
              if (timer.isActive) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: timer.isSaving
                        ? null
                        : () => _handleStopAndSave(context, ref),
                    icon: timer.isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.stop_circle_outlined),
                    label: Text(timer.isSaving ? 'Saving...' : 'Stop & Save'),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                IconButton(
                  onPressed: timer.isSaving ? null : () => notifier.discard(),
                  icon: const Icon(Icons.restart_alt_rounded),
                  tooltip: 'Reset timer',
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: <Widget>[
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: timer.subject,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    isDense: true,
                    prefixIcon: Icon(Icons.book_outlined, size: 18),
                  ),
                  items: subjectOptions
                      .map(
                        (subject) => DropdownMenuItem<String>(
                          value: subject,
                          child: Text(
                            subject,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: timer.isSaving
                      ? null
                      : (value) {
                          if (value != null) notifier.setSubject(value);
                        },
                ),
              ),
              if (pendingTasks.isNotEmpty || timer.linkedTaskId != null) ...<Widget>[
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: pendingTasks.any(
                      (task) => task.id == timer.linkedTaskId,
                    )
                        ? timer.linkedTaskId
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Linked task',
                      isDense: true,
                      prefixIcon: Icon(Icons.link_rounded, size: 18),
                    ),
                    items: <DropdownMenuItem<String?>>[
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('None'),
                      ),
                      ...pendingTasks.map(
                        (task) => DropdownMenuItem<String?>(
                          value: task.id,
                          child: Text(
                            task.title,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: timer.isSaving
                        ? null
                        : (taskId) {
                            if (taskId == null) {
                              notifier.linkTask(taskId: null, taskTitle: null);
                              return;
                            }
                            final task = pendingTasks.firstWhere(
                              (item) => item.id == taskId,
                            );
                            notifier.linkTask(
                              taskId: task.id,
                              taskTitle: task.title,
                              subject: task.subject,
                            );
                          },
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
