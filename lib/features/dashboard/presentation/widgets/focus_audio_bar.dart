import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../domain/lofi_state.dart';
import '../providers/lofi_provider.dart';

/// Compact horizontal Lo-Fi Audio bar rendered at the bottom of Focus Mode,
/// synced with the existing [lofiMusicProvider] so music continues seamlessly.
class FocusAudioBar extends ConsumerWidget {
  const FocusAudioBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lofi = ref.watch(lofiMusicProvider);
    final notifier = ref.read(lofiMusicProvider.notifier);

    return Container(
      constraints: const BoxConstraints(maxWidth: 560),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(
          color: lofi.isPlaying
              ? scheme.secondary.withValues(alpha: 0.45)
              : scheme.outline,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: IconButton.filledTonal(
              onPressed: () {
                if (!lofi.isEnabled) {
                  notifier.setEnabled(true);
                }
                notifier.togglePreview();
              },
              icon: Icon(
                lofi.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                size: 18,
              ),
              tooltip: lofi.isPlaying ? 'Pause music' : 'Play music',
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          PopupMenuButton<LofiTrack>(
            tooltip: 'Select track',
            onSelected: (track) async {
              if (!lofi.isEnabled) {
                await notifier.setEnabled(true);
              }
              await notifier.selectTrack(track);
            },
            itemBuilder: (context) => LofiTrack.values
                .where((track) => !track.isCustom || lofi.customUrl.isNotEmpty)
                .map(
                  (track) => PopupMenuItem<LofiTrack>(
                    value: track,
                    child: Row(
                      children: <Widget>[
                        Icon(
                          lofi.selectedTrack == track
                              ? Icons.check_rounded
                              : Icons.music_note_rounded,
                          size: 16,
                          color: lofi.selectedTrack == track
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(track.label),
                      ],
                    ),
                  ),
                )
                .toList(growable: false),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.headphones_rounded,
                      size: 14,
                      color: lofi.isPlaying
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      lofi.selectedTrack.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.arrow_drop_down_rounded,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Icon(
            lofi.volume <= 0.01
                ? Icons.volume_off_rounded
                : Icons.volume_up_rounded,
            size: 16,
            color: scheme.onSurfaceVariant,
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: lofi.volume,
                onChanged: notifier.setVolume,
              ),
            ),
          ),
          SizedBox(
            width: 32,
            child: Text(
              '${(lofi.volume * 100).round()}%',
              textAlign: TextAlign.end,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
