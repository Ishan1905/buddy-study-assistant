import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/daily_goal_card.dart';
import '../widgets/kpi_grid.dart';
import '../widgets/lofi_music_control.dart';
import '../widgets/session_history_list.dart';
import '../widgets/session_timer_card.dart';
import '../widgets/weekly_activity_chart.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final authUser = ref.watch(authStateProvider).asData?.value;
    final email = profile?.email ?? authUser?.email ?? '';
    final emailPrefix =
        email.contains('@') ? email.substring(0, email.indexOf('@')) : '';
    final displayName = (profile != null && profile.displayName.trim().isNotEmpty)
        ? profile.displayName.trim()
        : (authUser?.displayName?.trim().isNotEmpty == true
            ? authUser!.displayName!.trim()
            : (emailPrefix.isNotEmpty ? emailPrefix : 'Student'));

    final sessionsAsync = ref.watch(sessionsStreamProvider);
    final stats = ref.watch(dashboardStatsProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 820;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.xxxl,
                  ),
                  children: <Widget>[
                    _GreetingHeader(displayName: displayName),
                    const SizedBox(height: AppSpacing.lg),
                    KpiGrid(stats: stats),
                    const SizedBox(height: AppSpacing.lg),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Expanded(
                            flex: 5,
                            child: SessionTimerCard(),
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                DailyGoalCard(stats: stats),
                                const SizedBox(height: AppSpacing.lg),
                                const LofiMusicControl(),
                                const SizedBox(height: AppSpacing.lg),
                                sessionsAsync.when(
                                  loading: () => const LoadingStateView(
                                    message: 'Loading study activity...',
                                  ),
                                  error: (_, _) => ErrorStateView(
                                    message:
                                        'Could not load study sessions right now.',
                                    onRetry: () =>
                                        ref.invalidate(sessionsStreamProvider),
                                  ),
                                  data: (_) => WeeklyActivityChart(
                                    buckets: stats.weeklyBuckets,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    else ...<Widget>[
                      const SessionTimerCard(),
                      const SizedBox(height: AppSpacing.lg),
                      DailyGoalCard(stats: stats),
                      const SizedBox(height: AppSpacing.lg),
                      const LofiMusicControl(),
                      const SizedBox(height: AppSpacing.lg),
                      sessionsAsync.when(
                        loading: () => const LoadingStateView(
                          message: 'Loading study activity...',
                        ),
                        error: (_, _) => ErrorStateView(
                          message: 'Could not load study sessions right now.',
                          onRetry: () => ref.invalidate(sessionsStreamProvider),
                        ),
                        data: (_) =>
                            WeeklyActivityChart(buckets: stats.weeklyBuckets),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    sessionsAsync.when(
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                      data: (sessions) =>
                          SessionHistoryList(sessions: sessions),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Live greeting header displaying the current date, greeting, and wall-clock time.
class _GreetingHeader extends ConsumerWidget {
  const _GreetingHeader({required this.displayName});

  final String displayName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = ref.watch(clockNowProvider).asData?.value ?? DateTime.now();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                AppDateUtils.formatGreetingDate(now),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${AppDateUtils.timeOfDayGreeting(now)}, $displayName',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: Border.all(color: scheme.outline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.schedule_rounded,
                size: 16,
                color: scheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                AppDateUtils.formatTime(now),
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
