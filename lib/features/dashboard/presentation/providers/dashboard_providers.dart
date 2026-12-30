import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../planner/data/task_model.dart';
import '../../../planner/presentation/providers/planner_providers.dart';
import '../../data/study_session_model.dart';
import '../../data/study_session_repository.dart';
import '../../domain/dashboard_stats.dart';

/// Emits the current local wall-clock [DateTime] every second for the live
/// Home header clock.
final clockNowProvider = StreamProvider<DateTime>((ref) {
  return Stream<DateTime>.multi((controller) {
    controller.add(DateTime.now());
    final timer = Timer.periodic(const Duration(seconds: 1), (_) {
      controller.add(DateTime.now());
    });
    controller.onCancel = timer.cancel;
  });
});

final studySessionRepositoryProvider = Provider<StudySessionRepository>((ref) {
  return StudySessionRepository();
});

final sessionsStreamProvider = StreamProvider<List<StudySession>>((ref) {
  final uid = ref.watch(authStateProvider).asData?.value?.uid;
  if (uid == null) {
    return Stream<List<StudySession>>.value(const <StudySession>[]);
  }
  return ref.watch(studySessionRepositoryProvider).watchSessions(uid);
});

/// Computes KPIs, streak, daily goal progress, and 7-day chart buckets live.
final dashboardStatsProvider = Provider<DashboardStats>((ref) {
  final tasks = ref.watch(tasksStreamProvider).asData?.value ??
      const <StudyTask>[];
  final sessions = ref.watch(sessionsStreamProvider).asData?.value ??
      const <StudySession>[];
  final profile = ref.watch(userProfileProvider).asData?.value;

  return DashboardStats.compute(
    tasks: tasks,
    sessions: sessions,
    dailyGoalMinutes:
        profile?.dailyGoalMinutes ?? AppConstants.defaultDailyGoalMinutes,
  );
});
