import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/study_session_model.dart';
import '../../data/timer_persistence.dart';
import '../../domain/timer_state.dart';
import 'dashboard_providers.dart';

final timerPersistenceProvider = Provider<TimerPersistence>((ref) {
  return TimerPersistence(ref.watch(sharedPreferencesProvider));
});

/// Emits the current wall-clock [DateTime] once per second ONLY while the
/// study timer is running. This keeps `TimerState` equality intact under
/// Riverpod 3.x's `==` filtering while driving smooth 1-second UI updates.
final timerNowProvider = StreamProvider<DateTime>((ref) {
  final isRunning = ref.watch(
    sessionTimerProvider.select((state) => state.isRunning),
  );
  if (!isRunning) {
    return Stream<DateTime>.value(DateTime.now());
  }
  return Stream<DateTime>.multi((controller) {
    controller.add(DateTime.now());
    final sub = Timer.periodic(const Duration(seconds: 1), (_) {
      controller.add(DateTime.now());
    });
    controller.onCancel = sub.cancel;
  });
});

/// Drift-free session timer Notifier backed by wall-clock `DateTime` deltas
/// and persisted in `SharedPreferences`.
final sessionTimerProvider = NotifierProvider<SessionTimerNotifier, TimerState>(
  SessionTimerNotifier.new,
  retry: (retryCount, error) => null,
);

class SessionTimerNotifier extends Notifier<TimerState> {
  @override
  TimerState build() {
    final restored = ref.read(timerPersistenceProvider).load();
    return restored ?? const TimerState();
  }

  Future<void> _persist() async {
    await ref.read(timerPersistenceProvider).save(state);
  }

  Future<void> setMode(StudyTimerMode mode) async {
    if (state.isActive || state.mode == mode) return;
    state = state.copyWith(mode: mode);
    await _persist();
  }

  Future<void> setSubject(String subject) async {
    if (state.subject == subject) return;
    state = state.copyWith(subject: subject);
    await _persist();
  }

  Future<void> linkTask({
    required String? taskId,
    required String? taskTitle,
    String? subject,
  }) async {
    state = state.copyWith(
      linkedTaskId: taskId,
      linkedTaskTitle: taskTitle,
      clearLinkedTask: taskId == null,
      subject: (subject != null && subject.trim().isNotEmpty)
          ? subject.trim()
          : state.subject,
    );
    await _persist();
  }

  Future<void> startOrResume() async {
    final now = DateTime.now();
    if (state.isIdle) {
      state = state.start(now: now);
    } else if (state.isPaused) {
      state = state.resume(now: now);
    } else {
      return;
    }
    await _persist();
  }

  Future<void> pause() async {
    if (!state.isRunning) return;
    state = state.pause(now: DateTime.now());
    await _persist();
  }

  Future<void> discard() async {
    state = state.reset();
    await ref.read(timerPersistenceProvider).clear();
  }

  int currentElapsedSeconds() => state.elapsedSecondsAt(DateTime.now());

  /// Saves the completed session to `users/{uid}/study_sessions/{sessionId}`.
  /// Returns `null` if elapsed time is below the minimum valid duration or if
  /// no user is authenticated.
  Future<StudySession?> stopAndSave() async {
    final uid = ref.read(authStateProvider).asData?.value?.uid;
    if (uid == null) return null;

    final now = DateTime.now();
    final elapsed = state.elapsedSecondsAt(now);
    if (elapsed < AppConstants.minimumValidSessionSeconds) {
      return null;
    }

    final startedAt = state.sessionStartedAt ??
        now.subtract(Duration(seconds: elapsed));
    final snapshot = state;
    state = state.copyWith(isSaving: true);

    try {
      final session = StudySession(
        id: '',
        subject: snapshot.subject,
        linkedTaskId: snapshot.linkedTaskId,
        mode: snapshot.mode,
        durationSeconds: elapsed,
        startedAt: startedAt.toLocal(),
        endedAt: now.toLocal(),
        dateKey: AppDateUtils.toDateKey(startedAt.toLocal()),
      );
      final saved = await ref
          .read(studySessionRepositoryProvider)
          .addSession(uid, session);

      if (!ref.mounted) return saved;
      state = snapshot.reset();
      await ref.read(timerPersistenceProvider).clear();
      return saved;
    } catch (_) {
      if (!ref.mounted) return null;
      state = snapshot.pause(now: now).copyWith(isSaving: false);
      rethrow;
    }
  }
}
