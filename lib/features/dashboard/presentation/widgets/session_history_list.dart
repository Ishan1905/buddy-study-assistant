import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/study_session_model.dart';
import '../providers/dashboard_providers.dart';

/// Displays completed study sessions on Home with delete + Undo support.
class SessionHistoryList extends ConsumerWidget {
  const SessionHistoryList({super.key, required this.sessions});

  final List<StudySession> sessions;

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    StudySession session,
  ) async {
    final uid = ref.read(authStateProvider).asData?.value?.uid;
    if (uid == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete session?'),
        content: Text(
          'Remove the ${DurationFormatter.formatCompact(session.durationSeconds)} '
          '${session.subject} session from your history?',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final repo = ref.read(studySessionRepositoryProvider);
    await repo.deleteSession(uid, session.id);

    if (context.mounted) {
      AppSnackbar.showUndo(
        context,
        message: 'Session deleted.',
        onUndo: () => repo.restoreSession(uid, session),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(Icons.history_rounded, size: 20, color: scheme.primary),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Recent Session History',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (sessions.isEmpty)
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md + 2,
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.timer_outlined,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm + 2),
                Text(
                  'No sessions recorded yet.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sessions.length > 20 ? 20 : sessions.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final session = sessions[index];
              final isPomodoro = session.mode == StudyTimerMode.pomodoro;
              return AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md + 2,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm + 2),
                      decoration: BoxDecoration(
                        color: (isPomodoro
                                ? scheme.secondary
                                : scheme.primary)
                            .withValues(alpha: 0.14),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusSm),
                      ),
                      child: Icon(
                        isPomodoro
                            ? Icons.hourglass_bottom_rounded
                            : Icons.timer_rounded,
                        size: 20,
                        color: isPomodoro ? scheme.secondary : scheme.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            session.subject,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${AppDateUtils.formatShortDate(session.startedAt)} · '
                            '${AppDateUtils.formatTime(session.startedAt)} · '
                            '${session.mode.label}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm + 2,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                      ),
                      child: Text(
                        DurationFormatter.formatCompact(
                          session.durationSeconds,
                        ),
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _confirmDelete(context, ref, session),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: scheme.onSurfaceVariant,
                      ),
                      tooltip: 'Delete session',
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}
