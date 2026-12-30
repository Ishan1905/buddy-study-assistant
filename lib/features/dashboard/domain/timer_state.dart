import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../data/study_session_model.dart';

/// Lifecycle state for the drift-free study timer.
enum TimerStatus { idle, running, paused }

/// Immutable timer state whose elapsed seconds are always derived from
/// `accumulatedSeconds + (now - runningSince)` — never a blind `++` counter.
@immutable
class TimerState {
  const TimerState({
    this.status = TimerStatus.idle,
    this.mode = StudyTimerMode.stopwatch,
    this.subject = 'General',
    this.linkedTaskId,
    this.linkedTaskTitle,
    this.accumulatedSeconds = 0,
    this.runningSince,
    this.sessionStartedAt,
    this.pomodoroTargetSeconds = AppConstants.pomodoroFocusSeconds,
    this.isSaving = false,
  });

  final TimerStatus status;
  final StudyTimerMode mode;
  final String subject;
  final String? linkedTaskId;
  final String? linkedTaskTitle;

  /// Whole seconds accumulated across completed running intervals.
  final int accumulatedSeconds;

  /// Wall-clock UTC timestamp when the current running interval began.
  final DateTime? runningSince;

  /// Wall-clock timestamp when the overall session originally started.
  final DateTime? sessionStartedAt;

  /// Target duration for Pomodoro focus mode.
  final int pomodoroTargetSeconds;

  final bool isSaving;

  bool get isIdle => status == TimerStatus.idle;
  bool get isRunning => status == TimerStatus.running;
  bool get isPaused => status == TimerStatus.paused;
  bool get isActive => status != TimerStatus.idle;

  /// Calculates total elapsed seconds relative to [now] without timer drift.
  int elapsedSecondsAt(DateTime now) {
    if (status != TimerStatus.running || runningSince == null) {
      return accumulatedSeconds;
    }
    final delta = now.toUtc().difference(runningSince!.toUtc()).inSeconds;
    final safeDelta = delta < 0 ? 0 : delta;
    return accumulatedSeconds + safeDelta;
  }

  /// Remaining seconds in Pomodoro mode, or 0 once the focus target completes.
  int remainingSecondsAt(DateTime now) {
    final remaining = pomodoroTargetSeconds - elapsedSecondsAt(now);
    return remaining < 0 ? 0 : remaining;
  }

  /// Displayed clock seconds (counts up in Stopwatch, down in Pomodoro).
  int displaySecondsAt(DateTime now) {
    return mode == StudyTimerMode.pomodoro
        ? remainingSecondsAt(now)
        : elapsedSecondsAt(now);
  }

  /// Progress fraction in `[0.0, 1.0]` for the circular progress ring.
  double progressAt(DateTime now) {
    final elapsed = elapsedSecondsAt(now);
    if (mode == StudyTimerMode.pomodoro) {
      if (pomodoroTargetSeconds <= 0) return 0;
      return (elapsed / pomodoroTargetSeconds).clamp(0.0, 1.0);
    }
    // Smooth 60-minute loop indicator for Stopwatch mode.
    return ((elapsed % 3600) / 3600).clamp(0.0, 1.0);
  }

  bool isPomodoroCompleteAt(DateTime now) {
    return mode == StudyTimerMode.pomodoro &&
        isActive &&
        elapsedSecondsAt(now) >= pomodoroTargetSeconds;
  }

  /// Returns a new [TimerState] representing a running session.
  TimerState start({required DateTime now}) {
    final utcNow = now.toUtc();
    return copyWith(
      status: TimerStatus.running,
      runningSince: utcNow,
      sessionStartedAt: sessionStartedAt ?? utcNow,
    );
  }

  /// Captures the exact wall-clock delta into [accumulatedSeconds] and pauses.
  TimerState pause({required DateTime now}) {
    if (!isRunning) return this;
    return copyWith(
      status: TimerStatus.paused,
      accumulatedSeconds: elapsedSecondsAt(now),
      clearRunningSince: true,
    );
  }

  /// Resumes a paused session from the current wall clock.
  TimerState resume({required DateTime now}) {
    if (!isPaused) return this;
    return copyWith(
      status: TimerStatus.running,
      runningSince: now.toUtc(),
    );
  }

  /// Resets elapsed counters while preserving user mode/subject selection.
  TimerState reset() {
    return TimerState(
      mode: mode,
      subject: subject,
      linkedTaskId: linkedTaskId,
      linkedTaskTitle: linkedTaskTitle,
      pomodoroTargetSeconds: pomodoroTargetSeconds,
    );
  }

  TimerState copyWith({
    TimerStatus? status,
    StudyTimerMode? mode,
    String? subject,
    String? linkedTaskId,
    String? linkedTaskTitle,
    bool clearLinkedTask = false,
    int? accumulatedSeconds,
    DateTime? runningSince,
    bool clearRunningSince = false,
    DateTime? sessionStartedAt,
    bool clearSessionStartedAt = false,
    int? pomodoroTargetSeconds,
    bool? isSaving,
  }) {
    return TimerState(
      status: status ?? this.status,
      mode: mode ?? this.mode,
      subject: subject ?? this.subject,
      linkedTaskId:
          clearLinkedTask ? null : (linkedTaskId ?? this.linkedTaskId),
      linkedTaskTitle:
          clearLinkedTask ? null : (linkedTaskTitle ?? this.linkedTaskTitle),
      accumulatedSeconds: accumulatedSeconds ?? this.accumulatedSeconds,
      runningSince:
          clearRunningSince ? null : (runningSince ?? this.runningSince),
      sessionStartedAt: clearSessionStartedAt
          ? null
          : (sessionStartedAt ?? this.sessionStartedAt),
      pomodoroTargetSeconds:
          pomodoroTargetSeconds ?? this.pomodoroTargetSeconds,
      isSaving: isSaving ?? this.isSaving,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'status': status.name,
      'mode': mode.name,
      'subject': subject,
      'linkedTaskId': linkedTaskId,
      'linkedTaskTitle': linkedTaskTitle,
      'accumulatedSeconds': accumulatedSeconds,
      'runningSinceMs': runningSince?.toUtc().millisecondsSinceEpoch,
      'sessionStartedAtMs': sessionStartedAt?.toUtc().millisecondsSinceEpoch,
      'pomodoroTargetSeconds': pomodoroTargetSeconds,
    };
  }

  factory TimerState.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String?;
    final status = TimerStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => TimerStatus.idle,
    );
    final runningMs = json['runningSinceMs'] as int?;
    final startedMs = json['sessionStartedAtMs'] as int?;

    return TimerState(
      status: status,
      mode: StudyTimerMode.fromString(json['mode'] as String?),
      subject: (json['subject'] as String?) ?? 'General',
      linkedTaskId: json['linkedTaskId'] as String?,
      linkedTaskTitle: json['linkedTaskTitle'] as String?,
      accumulatedSeconds: (json['accumulatedSeconds'] as num?)?.toInt() ?? 0,
      runningSince: runningMs != null
          ? DateTime.fromMillisecondsSinceEpoch(runningMs, isUtc: true)
          : null,
      sessionStartedAt: startedMs != null
          ? DateTime.fromMillisecondsSinceEpoch(startedMs, isUtc: true)
          : null,
      pomodoroTargetSeconds: (json['pomodoroTargetSeconds'] as num?)?.toInt() ??
          AppConstants.pomodoroFocusSeconds,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TimerState &&
            runtimeType == other.runtimeType &&
            status == other.status &&
            mode == other.mode &&
            subject == other.subject &&
            linkedTaskId == other.linkedTaskId &&
            linkedTaskTitle == other.linkedTaskTitle &&
            accumulatedSeconds == other.accumulatedSeconds &&
            runningSince == other.runningSince &&
            sessionStartedAt == other.sessionStartedAt &&
            pomodoroTargetSeconds == other.pomodoroTargetSeconds &&
            isSaving == other.isSaving;
  }

  @override
  int get hashCode => Object.hash(
        status,
        mode,
        subject,
        linkedTaskId,
        linkedTaskTitle,
        accumulatedSeconds,
        runningSince,
        sessionStartedAt,
        pomodoroTargetSeconds,
        isSaving,
      );
}
