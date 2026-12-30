import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/dashboard_stats.dart';

/// 7-day study activity bar chart powered live by `fl_chart`.
class WeeklyActivityChart extends StatelessWidget {
  const WeeklyActivityChart({super.key, required this.buckets});

  final List<DailyStudyBucket> buckets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final maxMinutes = buckets.fold<double>(
      0,
      (best, bucket) => bucket.minutes > best ? bucket.minutes : best,
    );
    final chartMaxY = maxMinutes <= 0
        ? 60.0
        : (maxMinutes * 1.25).clamp(30.0, 9999.0);
    final todayKey = AppDateUtils.toDateKey(DateTime.now());

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.bar_chart_rounded, size: 20, color: scheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  '7-Day Study Activity',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                'minutes / day',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: chartMaxY,
                    gridData: FlGridData(
                      drawVerticalLine: false,
                      horizontalInterval: chartMaxY / 4,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: scheme.outline.withValues(alpha: 0.5),
                        strokeWidth: 1,
                        dashArray: const <int>[4, 4],
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => scheme.inverseSurface,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          final bucket = buckets[group.x];
                          final mins = bucket.minutes.round();
                          return BarTooltipItem(
                            '${AppDateUtils.formatShortDate(bucket.date)}\n$mins min',
                            theme.textTheme.labelSmall!.copyWith(
                              color: scheme.onInverseSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 34,
                          interval: chartMaxY / 2,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              '${value.round()}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();
                            if (index < 0 || index >= buckets.length) {
                              return const SizedBox.shrink();
                            }
                            final bucket = buckets[index];
                            final isToday = bucket.dateKey == todayKey;
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                AppDateUtils.formatWeekdayShort(bucket.date),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: isToday
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: isToday
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List<BarChartGroupData>.generate(
                      buckets.length,
                      (index) {
                        final bucket = buckets[index];
                        final isToday = bucket.dateKey == todayKey;
                        return BarChartGroupData(
                          x: index,
                          barRods: <BarChartRodData>[
                            BarChartRodData(
                              toY: bucket.minutes,
                              width: 22,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                              color: isToday
                                  ? scheme.primary
                                  : scheme.primary.withValues(alpha: 0.42),
                              backDrawRodData: BackgroundBarChartRodData(
                                show: true,
                                toY: chartMaxY,
                                color: scheme.surfaceContainerHighest
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                if (maxMinutes <= 0)
                  IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surface.withValues(alpha: 0.88),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        border: Border.all(color: scheme.outline),
                      ),
                      child: Text(
                        'Complete your first session to see trends',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
