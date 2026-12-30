import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../data/task_model.dart';

/// Modular task row card with animated completion strikethrough, priority
/// badge, due date indicator, and Focus jump-to-timer action.
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onToggleComplete,
    required this.onFocus,
    required this.onEdit,
    required this.onDelete,
  });

  final StudyTask task;
  final VoidCallback onToggleComplete;
  final VoidCallback onFocus;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final priorityColor = AppColors.priorityColor(task.priority.name);
    final isOverdue = !task.isCompleted &&
        task.dueDate != null &&
        AppDateUtils.isOverdue(task.dueDate!);

    return AppCard(
      onTap: onEdit,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Checkbox(
            value: task.isCompleted,
            onChanged: (_) => onToggleComplete(),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AnimatedDefaultTextStyle(
                  duration: AppSpacing.animFast,
                  style: theme.textTheme.titleSmall!.copyWith(
                    fontWeight: FontWeight.w700,
                    decoration: task.isCompleted
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    color: task.isCompleted
                        ? scheme.onSurfaceVariant
                        : scheme.onSurface,
                  ),
                  child: Text(task.title),
                ),
                if (task.description.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    task.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    _Badge(
                      label: task.subject,
                      color: scheme.primary,
                    ),
                    _Badge(
                      label: task.priority.label,
                      color: priorityColor,
                    ),
                    if (task.dueDate != null)
                      _Badge(
                        label: isOverdue
                            ? 'Overdue · ${AppDateUtils.formatShortDate(task.dueDate!)}'
                            : AppDateUtils.formatShortDate(task.dueDate!),
                        color: isOverdue
                            ? AppColors.error
                            : scheme.onSurfaceVariant,
                        icon: Icons.event_outlined,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (!task.isCompleted)
                IconButton(
                  onPressed: onFocus,
                  icon: Icon(
                    Icons.play_circle_outline_rounded,
                    color: scheme.primary,
                  ),
                  tooltip: 'Focus on this task',
                  visualDensity: VisualDensity.compact,
                ),
              IconButton(
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                tooltip: 'Delete task',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
