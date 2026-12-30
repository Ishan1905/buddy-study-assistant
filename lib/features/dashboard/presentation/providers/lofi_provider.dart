import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme_provider.dart';
import '../../domain/lofi_state.dart';
import 'timer_provider.dart';

const String _prefLofiEnabled = 'buddy_lofi_enabled';
const String _prefLofiTrack = 'buddy_lofi_track';
const String _prefLofiVolume = 'buddy_lofi_volume';
const String _prefLofiCustomUrl = 'buddy_lofi_custom_url';

/// Manages looping focus music playback for both Stopwatch and Pomodoro timers.
final lofiMusicProvider = NotifierProvider<LofiMusicNotifier, LofiState>(
  LofiMusicNotifier.new,
  retry: (retryCount, error) => null,
);

class LofiMusicNotifier extends Notifier<LofiState> {
  AudioPlayer? _player;

  AudioPlayer _ensurePlayer() {
    if (_player != null) return _player!;
    final player = AudioPlayer();
    _player = player;
    return player;
  }

  @override
  LofiState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final enabled = prefs.getBool(_prefLofiEnabled) ?? false;
    final track = LofiTrack.fromName(prefs.getString(_prefLofiTrack));
    final savedVolume = prefs.getDouble(_prefLofiVolume);
    final volume = (savedVolume ?? 0.55).clamp(0.0, 1.0);
    final customUrl = prefs.getString(_prefLofiCustomUrl) ?? '';

    ref.onDispose(() {
      final player = _player;
      _player = null;
      if (player != null) {
        unawaited(player.dispose());
      }
    });

    // Automatically sync playback with the active study timer lifecycle.
    ref.listen(sessionTimerProvider, (previous, next) {
      if (!state.isEnabled) return;

      final wasRunning = previous?.isRunning ?? false;
      if (next.isRunning && !wasRunning) {
        unawaited(play());
      } else if (!next.isRunning && wasRunning) {
        unawaited(pause());
      }
    });

    return LofiState(
      isEnabled: enabled,
      selectedTrack: track,
      volume: volume,
      customUrl: customUrl,
    );
  }

  Future<void> setEnabled(bool enabled) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_prefLofiEnabled, enabled);
    if (!ref.mounted) return;

    state = state.copyWith(isEnabled: enabled, clearError: true);

    if (enabled) {
      final timer = ref.read(sessionTimerProvider);
      if (timer.isRunning) {
        await play();
      }
    } else {
      await stop();
    }
  }

  Future<void> selectTrack(LofiTrack track) async {
    if (state.selectedTrack == track) return;
    final wasPlaying = state.isPlaying;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_prefLofiTrack, track.name);
    if (!ref.mounted) return;

    state = state.copyWith(selectedTrack: track, clearError: true);
    if (wasPlaying && !track.isCustom) {
      await play();
    } else if (wasPlaying && track.isCustom && state.customUrl.isNotEmpty) {
      await play();
    }
  }

  Future<void> setCustomUrl(String rawUrl) async {
    final trimmed = rawUrl.trim();
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_prefLofiCustomUrl, trimmed);
    if (!ref.mounted) return;

    state = state.copyWith(
      customUrl: trimmed,
      selectedTrack: LofiTrack.customStream,
      clearError: true,
    );
    if (trimmed.isNotEmpty) {
      await play();
    }
  }

  Future<void> setVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    state = state.copyWith(volume: clamped);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setDouble(_prefLofiVolume, clamped);
    if (!ref.mounted) return;

    try {
      await _player?.setVolume(clamped);
    } catch (error) {
      debugPrint('Music volume error: $error');
    }
  }

  Future<void> togglePreview() async {
    if (state.isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> play() async {
    // If user previously left volume at 0%, bump gently on manual play so they
    // actually hear feedback.
    final effectiveVolume = state.volume <= 0.01 ? 0.55 : state.volume;
    if (effectiveVolume != state.volume) {
      state = state.copyWith(volume: effectiveVolume);
    }

    try {
      final player = _ensurePlayer();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(effectiveVolume);

      if (state.selectedTrack.isCustom) {
        final uri = Uri.tryParse(state.customUrl.trim());
        if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
          state = state.copyWith(
            isPlaying: false,
            errorMessage: 'Enter a valid http/https audio stream URL.',
          );
          return;
        }
        await player.play(UrlSource(uri.toString()));
      } else {
        final assetPath = state.selectedTrack.assetPath!;
        try {
          await player.play(AssetSource(assetPath));
        } catch (assetError) {
          // Fallback to BytesSource (helps on Web / desktop when asset MIME or
          // relative path resolution differs).
          debugPrint('AssetSource failed ($assetError); trying BytesSource.');
          final byteData = await rootBundle.load('assets/$assetPath');
          await player.play(
            BytesSource(
              byteData.buffer.asUint8List(),
              mimeType: 'audio/wav',
            ),
          );
        }
      }

      if (!ref.mounted) return;
      state = state.copyWith(isPlaying: true, clearError: true);
    } on MissingPluginException {
      if (!ref.mounted) return;
      state = state.copyWith(
        isPlaying: false,
        errorMessage:
            'Audio plugin not loaded yet. Stop and re-run `flutter run` (full rebuild).',
      );
    } catch (error) {
      debugPrint('Music playback error: $error');
      if (!ref.mounted) return;
      final detail = error.toString().toLowerCase();
      final message = state.selectedTrack.isCustom
          ? 'Could not stream that URL. Check the link and your connection.'
          : (detail.contains('missingplugin')
              ? 'Audio plugin not loaded yet. Stop and re-run `flutter run`.'
              : 'Playback failed: ${error.toString().split('\n').first}');
      state = state.copyWith(
        isPlaying: false,
        errorMessage: message,
      );
    }
  }

  Future<void> pause() async {
    try {
      await _player?.pause();
    } catch (error) {
      debugPrint('Music pause error: $error');
    }
    if (!ref.mounted) return;
    state = state.copyWith(isPlaying: false);
  }

  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (error) {
      debugPrint('Music stop error: $error');
    }
    if (!ref.mounted) return;
    state = state.copyWith(isPlaying: false);
  }
}
