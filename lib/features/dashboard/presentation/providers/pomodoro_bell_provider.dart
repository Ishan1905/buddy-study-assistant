import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'timer_provider.dart';

/// Tracks Pomodoro 25-minute completion events and rings the bell chime once
/// per completed focus session.
final pomodoroBellProvider =
    NotifierProvider<PomodoroBellNotifier, DateTime?>(
  PomodoroBellNotifier.new,
  retry: (retryCount, error) => null,
);

class PomodoroBellNotifier extends Notifier<DateTime?> {
  AudioPlayer? _bellPlayer;
  DateTime? _lastRungSessionStart;

  AudioPlayer _ensurePlayer() => _bellPlayer ??= AudioPlayer();

  @override
  DateTime? build() {
    ref.onDispose(() {
      final player = _bellPlayer;
      _bellPlayer = null;
      if (player != null) {
        unawaited(player.dispose());
      }
    });

    ref.listen(timerNowProvider, (_, next) {
      final now = next.asData?.value;
      if (now == null) return;
      _checkCompletion(now);
    });

    ref.listen(sessionTimerProvider, (_, next) {
      if (next.isIdle) {
        _lastRungSessionStart = null;
        if (state != null) state = null;
      }
    });

    return null;
  }

  void _checkCompletion(DateTime now) {
    final timer = ref.read(sessionTimerProvider);
    if (!timer.isPomodoroCompleteAt(now)) return;

    final sessionStart = timer.sessionStartedAt;
    if (sessionStart != null && _lastRungSessionStart == sessionStart) {
      return;
    }

    _lastRungSessionStart = sessionStart;
    state = now;
    unawaited(ringBell());
  }

  Future<void> ringBell() async {
    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {
      // Haptics unavailable on desktop/web; ignore safely.
    }

    try {
      final player = _ensurePlayer();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(0.9);
      try {
        await player.play(AssetSource('audio/pomodoro_bell.wav'));
      } catch (_) {
        final data = await rootBundle.load('assets/audio/pomodoro_bell.wav');
        await player.play(
          BytesSource(data.buffer.asUint8List(), mimeType: 'audio/wav'),
        );
      }
    } catch (error) {
      debugPrint('Pomodoro bell playback error: $error');
    }
  }
}
