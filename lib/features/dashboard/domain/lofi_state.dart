import 'package:flutter/foundation.dart';

/// Bundled offline focus music tracks plus an optional custom stream URL.
enum LofiTrack {
  chillBeats(
    label: 'Chill Beats',
    assetPath: 'audio/lofi_chill.wav',
  ),
  softPiano(
    label: 'Soft Piano',
    assetPath: 'audio/lofi_piano.wav',
  ),
  nightSynth(
    label: 'Night Synth',
    assetPath: 'audio/lofi_synth.wav',
  ),
  rainyWindow(
    label: 'Rainy Window',
    assetPath: 'audio/lofi_rain.wav',
  ),
  deepFocus(
    label: 'Deep Focus',
    assetPath: 'audio/lofi_focus.wav',
  ),
  customStream(
    label: 'Custom URL',
    assetPath: null,
  );

  const LofiTrack({
    required this.label,
    required this.assetPath,
  });

  final String label;
  final String? assetPath;

  bool get isCustom => this == LofiTrack.customStream;

  static LofiTrack fromName(String? raw) {
    return LofiTrack.values.firstWhere(
      (track) => track.name == raw,
      orElse: () => LofiTrack.chillBeats,
    );
  }
}

/// Immutable state for the Focus Music & Lo-Fi controller.
@immutable
class LofiState {
  const LofiState({
    this.isEnabled = false,
    this.isPlaying = false,
    this.selectedTrack = LofiTrack.chillBeats,
    this.volume = 0.55,
    this.customUrl = '',
    this.errorMessage,
  });

  final bool isEnabled;
  final bool isPlaying;
  final LofiTrack selectedTrack;
  final double volume;
  final String customUrl;
  final String? errorMessage;

  LofiState copyWith({
    bool? isEnabled,
    bool? isPlaying,
    LofiTrack? selectedTrack,
    double? volume,
    String? customUrl,
    String? errorMessage,
    bool clearError = false,
  }) {
    return LofiState(
      isEnabled: isEnabled ?? this.isEnabled,
      isPlaying: isPlaying ?? this.isPlaying,
      selectedTrack: selectedTrack ?? this.selectedTrack,
      volume: volume ?? this.volume,
      customUrl: customUrl ?? this.customUrl,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is LofiState &&
            runtimeType == other.runtimeType &&
            isEnabled == other.isEnabled &&
            isPlaying == other.isPlaying &&
            selectedTrack == other.selectedTrack &&
            volume == other.volume &&
            customUrl == other.customUrl &&
            errorMessage == other.errorMessage;
  }

  @override
  int get hashCode => Object.hash(
        isEnabled,
        isPlaying,
        selectedTrack,
        volume,
        customUrl,
        errorMessage,
      );
}
