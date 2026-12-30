import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/dashboard_stats.dart';

/// Responsive 2x2 / 4-column grid of KPI cards with crisp numeric hierarchy
/// and compact vertical padding.
class KpiGrid extends StatelessWidget {
  const KpiGrid({super.key, required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final items = <_KpiData>[
      _KpiData(
        label: 'Pending Tasks',
        value: '${stats.pendingTasksCount}',
        icon: Icons.task_alt_rounded,
        color: AppColors.warning,
      ),
      _KpiData(
        label: 'Total Study Time',
        value: DurationFormatter.formatCompact(stats.totalStudySeconds),
        icon: Icons.hourglass_bottom_rounded,
        color: AppColors.primaryDark,
      ),
      _KpiData(
        label: "Today's Study",
        value: DurationFormatter.formatCompact(stats.todayStudySeconds),
        icon: Icons.today_rounded,
        color: AppColors.success,
      ),
      _KpiData(
        label: 'Current Streak',
        value:
            '${stats.currentStreakDays} ${stats.currentStreakDays == 1 ? 'day' : 'days'}',
        icon: Icons.local_fire_department_rounded,
        color: const Color(0xFFF97316),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 680 ? 4 : 2;
        final itemWidth =
            (constraints.maxWidth - AppSpacing.md * (crossAxisCount - 1)) /
                crossAxisCount;

        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: items
              .map(
                (item) => SizedBox(
                  width: itemWidth,
                  child: _KpiCard(data: item),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _KpiData {
  const _KpiData({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.data});

  final _KpiData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm + 1),
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(data.icon, size: 18, color: data.color),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  data.value,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    height: 1.15,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  data.label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
