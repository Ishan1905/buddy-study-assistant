import 'package:flutter_test/flutter_test.dart';
import 'package:study_buddy/features/dashboard/data/study_session_model.dart';
import 'package:study_buddy/features/dashboard/domain/timer_state.dart';

void main() {
  group('TimerState drift-free elapsed calculation', () {
    test('starts at 0 and computes elapsed seconds from wall-clock delta', () {
      final t0 = DateTime.utc(2026, 12, 28, 10, 0, 0);
      final running = const TimerState().start(now: t0);

      expect(running.isRunning, isTrue);
      expect(running.elapsedSecondsAt(t0), 0);
      expect(
        running.elapsedSecondsAt(t0.add(const Duration(seconds: 42))),
        42,
      );
    });

    test('accumulates elapsed seconds across pause and resume', () {
      final t0 = DateTime.utc(2026, 12, 28, 10, 0, 0);
      final running = const TimerState().start(now: t0);

      // Pause after 2 minutes (120s).
      final paused = running.pause(now: t0.add(const Duration(minutes: 2)));
      expect(paused.isPaused, isTrue);
      expect(paused.accumulatedSeconds, 120);
      // While paused, elapsed does not grow even as time passes.
      expect(
        paused.elapsedSecondsAt(t0.add(const Duration(minutes: 10))),
        120,
      );

      // Resume at t0 + 10m and check at t0 + 11m30s (+90s = 210s total).
      final resumed = paused.resume(now: t0.add(const Duration(minutes: 10)));
      expect(resumed.isRunning, isTrue);
      expect(
        resumed.elapsedSecondsAt(
          t0.add(const Duration(minutes: 11, seconds: 30)),
        ),
        210,
      );
    });

    test('handles simulated background jump accurately without drift', () {
      final t0 = DateTime.utc(2026, 12, 28, 10, 0, 0);
      final running = const TimerState(
        mode: StudyTimerMode.pomodoro,
        pomodoroTargetSeconds: 1500,
      ).start(now: t0);

      // App backgrounded for 20 minutes.
      final afterJump = t0.add(const Duration(minutes: 20));
      expect(running.elapsedSecondsAt(afterJump), 1200);
      expect(running.remainingSecondsAt(afterJump), 300);
      expect(running.progressAt(afterJump), closeTo(0.8, 0.0001));
      expect(running.isPomodoroCompleteAt(afterJump), isFalse);

      // Past 25 minutes completes Pomodoro cleanly and clamps remaining to 0.
      final afterComplete = t0.add(const Duration(minutes: 26));
      expect(running.remainingSecondsAt(afterComplete), 0);
      expect(running.progressAt(afterComplete), 1.0);
      expect(running.isPomodoroCompleteAt(afterComplete), isTrue);
    });

    test('reset clears elapsed state while preserving mode and subject', () {
      final t0 = DateTime.utc(2026, 12, 28, 10, 0, 0);
      final running = const TimerState(
        mode: StudyTimerMode.pomodoro,
        subject: 'Computer Science',
      ).start(now: t0);

      final reset = running.reset();
      expect(reset.isIdle, isTrue);
      expect(reset.accumulatedSeconds, 0);
      expect(reset.runningSince, isNull);
      expect(reset.mode, StudyTimerMode.pomodoro);
      expect(reset.subject, 'Computer Science');
    });
  });
}
