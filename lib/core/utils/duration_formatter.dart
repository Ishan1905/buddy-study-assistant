/// Formatting helpers for study durations.
abstract final class DurationFormatter {
  /// Formats seconds as `MM:SS` (under an hour) or `HH:MM:SS`.
  static String formatClock(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final hours = safe ~/ 3600;
    final minutes = (safe % 3600) ~/ 60;
    final seconds = safe % 60;

    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');

    if (hours > 0) {
      final hh = hours.toString().padLeft(2, '0');
      return '$hh:$mm:$ss';
    }
    return '$mm:$ss';
  }

  /// Formats seconds compactly for KPI cards and history badges (e.g., `2h 15m`, `45m`, `30s`).
  static String formatCompact(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    if (safe < 60) return '${safe}s';

    final hours = safe ~/ 3600;
    final minutes = (safe % 3600) ~/ 60;

    if (hours == 0) return '${minutes}m';
    if (minutes == 0) return '${hours}h';
    return '${hours}h ${minutes}m';
  }

  /// Formats minutes compactly (e.g., `2h` or `1h 30m`).
  static String formatMinutes(int totalMinutes) =>
      formatCompact(totalMinutes * 60);
}
