import 'package:flutter/foundation.dart';

import '../../../core/utils/date_utils.dart';
import '../../planner/data/task_model.dart';
import '../data/study_session_model.dart';

/// Single day bucket for the 7-day study activity bar chart.
@immutable
class DailyStudyBucket {
  const DailyStudyBucket({
    required this.date,
    required this.dateKey,
    required this.seconds,
  });

  final DateTime date;
  final String dateKey;
  final int seconds;

  double get minutes => seconds / 60.0;
}

/// Aggregated dashboard metrics computed live from Firestore streams.
@immutable
class DashboardStats {
  const DashboardStats({
    required this.pendingTasksCount,
    required this.totalStudySeconds,
    required this.todayStudySeconds,
    required this.currentStreakDays,
    required this.dailyGoalMinutes,
    required this.weeklyBuckets,
  });

  final int pendingTasksCount;
  final int totalStudySeconds;
  final int todayStudySeconds;
  final int currentStreakDays;
  final int dailyGoalMinutes;
  final List<DailyStudyBucket> weeklyBuckets;

  double get dailyGoalProgress {
    final targetSeconds = dailyGoalMinutes * 60;
    if (targetSeconds <= 0) return 0;
    return (todayStudySeconds / targetSeconds).clamp(0.0, 1.0);
  }

  factory DashboardStats.compute({
    required List<StudyTask> tasks,
    required List<StudySession> sessions,
    required int dailyGoalMinutes,
    DateTime? now,
  }) {
    final anchor = (now ?? DateTime.now()).toLocal();
    final todayKey = AppDateUtils.toDateKey(anchor);
    final pendingTasks = tasks.where((task) => !task.isCompleted).length;

    var totalSeconds = 0;
    var todaySeconds = 0;
    final byDay = <String, int>{};

    for (final session in sessions) {
      final duration = session.durationSeconds < 0 ? 0 : session.durationSeconds;
      totalSeconds += duration;
      final key = session.dateKey.isNotEmpty
          ? session.dateKey
          : AppDateUtils.toDateKey(session.startedAt);
      byDay[key] = (byDay[key] ?? 0) + duration;
      if (key == todayKey) {
        todaySeconds += duration;
      }
    }

    final activeKeys = byDay.entries
        .where((entry) => entry.value > 0)
        .map((entry) => entry.key)
        .toSet();

    final lastSeven = AppDateUtils.lastSevenDays(anchor);
    final buckets = lastSeven
        .map(
          (date) {
            final key = AppDateUtils.toDateKey(date);
            return DailyStudyBucket(
              date: date,
              dateKey: key,
              seconds: byDay[key] ?? 0,
            );
          },
        )
        .toList(growable: false);

    return DashboardStats(
      pendingTasksCount: pendingTasks,
      totalStudySeconds: totalSeconds,
      todayStudySeconds: todaySeconds,
      currentStreakDays: AppDateUtils.calculateStreak(activeKeys, anchor),
      dailyGoalMinutes: dailyGoalMinutes,
      weeklyBuckets: buckets,
    );
  }
}
