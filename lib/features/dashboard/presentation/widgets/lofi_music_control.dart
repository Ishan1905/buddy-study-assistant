import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../domain/lofi_state.dart';
import '../providers/lofi_provider.dart';

/// Compact Focus Music control panel inside the Study Session Timer card.
class LofiMusicControl extends ConsumerStatefulWidget {
  const LofiMusicControl({super.key});

  @override
  ConsumerState<LofiMusicControl> createState() => _LofiMusicControlState();
}

class _LofiMusicControlState extends ConsumerState<LofiMusicControl> {
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: ref.read(lofiMusicProvider).customUrl,
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lofi = ref.watch(lofiMusicProvider);
    final notifier = ref.read(lofiMusicProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: lofi.isPlaying
              ? scheme.secondary.withValues(alpha: 0.45)
              : scheme.outline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.headphones_rounded,
                size: 18,
                color:
                    lofi.isEnabled ? scheme.secondary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Focus & Lo-Fi Music',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      lofi.isPlaying
                          ? 'Playing · ${lofi.selectedTrack.label}'
                          : lofi.selectedTrack.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: lofi.isPlaying
                            ? scheme.secondary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: lofi.isEnabled,
                onChanged: notifier.setEnabled,
              ),
            ],
          ),
          AnimatedCrossFade(
            duration: AppSpacing.animFast,
            crossFadeState: lofi.isEnabled
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: LofiTrack.values.map((track) {
                      final selected = lofi.selectedTrack == track;
                      return ChoiceChip(
                        label: Text(track.label),
                        selected: selected,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onSelected: (_) => notifier.selectTrack(track),
                      );
                    }).toList(growable: false),
                  ),
                  if (lofi.selectedTrack.isCustom) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _urlController,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              hintText: 'https://example.com/lofi-stream.mp3',
                              labelText: 'Stream URL',
                              isDense: true,
                            ),
                            onSubmitted: (value) => notifier.setCustomUrl(value),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        FilledButton.tonal(
                          onPressed: () =>
                              notifier.setCustomUrl(_urlController.text),
                          child: const Text('Load'),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: <Widget>[
                      IconButton.filledTonal(
                        onPressed: notifier.togglePreview,
                        icon: Icon(
                          lofi.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 18,
                        ),
                        tooltip: lofi.isPlaying ? 'Pause music' : 'Play music',
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        lofi.volume <= 0.01
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                      Expanded(
                        child: Slider(
                          value: lofi.volume,
                          onChanged: notifier.setVolume,
                        ),
                      ),
                      SizedBox(
                        width: 34,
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
                  if (lofi.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        lofi.errorMessage!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
