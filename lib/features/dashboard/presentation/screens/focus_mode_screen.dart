import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../data/study_session_model.dart';
import '../providers/pomodoro_bell_provider.dart';
import '../providers/timer_provider.dart';
import '../widgets/focus_audio_bar.dart';
import '../widgets/focus_scratchpad.dart';

/// Distraction-free fullscreen Focus Mode (`/focus`) with large circular ring,
/// synced Lo-Fi audio bar, Quick Scratchpad panel/sheet, and `Esc` / `Space`
/// keyboard shortcuts on desktop/web.
class FocusModeScreen extends ConsumerStatefulWidget {
  const FocusModeScreen({super.key});

  @override
  ConsumerState<FocusModeScreen> createState() => _FocusModeScreenState();
}

class _FocusModeScreenState extends ConsumerState<FocusModeScreen> {
  final TextEditingController _scratchpadController = TextEditingController();
  final FocusNode _scratchpadFocusNode = FocusNode();
  final FocusNode _keyboardFocusNode = FocusNode();
  bool _showDesktopScratchpad = false;

  @override
  void dispose() {
    _scratchpadController.dispose();
    _scratchpadFocusNode.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _exitFocusMode() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  void _toggleStartPause() {
    final timer = ref.read(sessionTimerProvider);
    final notifier = ref.read(sessionTimerProvider.notifier);
    if (timer.isSaving) return;
    if (timer.isRunning) {
      notifier.pause();
    } else {
      notifier.startOrResume();
    }
  }

  Future<void> _handleStopAndSave() async {
    final notifier = ref.read(sessionTimerProvider.notifier);
    final elapsed = notifier.currentElapsedSeconds();

    if (elapsed < AppConstants.minimumValidSessionSeconds) {
      final shouldDiscard = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Session too short'),
          content: Text(
            'Sessions under ${AppConstants.minimumValidSessionSeconds} seconds '
            'are not saved. Discard or continue focusing?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Continue'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      if (shouldDiscard == true) {
        await notifier.discard();
        if (mounted) {
          AppSnackbar.showInfo(context, 'Short session discarded.');
        }
      }
      return;
    }

    try {
      final saved = await notifier.stopAndSave();
      if (saved != null && mounted) {
        AppSnackbar.showSuccess(
          context,
          'Saved ${DurationFormatter.formatCompact(saved.durationSeconds)} of ${saved.subject}.',
        );
      }
    } catch (_) {
      if (mounted) {
        AppSnackbar.showError(
          context,
          'Could not save session. Your timer is paused safely—please retry.',
        );
      }
    }
  }

  Future<void> _toggleScratchpad(bool isWide, String subject) async {
    if (isWide) {
      setState(() => _showDesktopScratchpad = !_showDesktopScratchpad);
      if (!_showDesktopScratchpad) {
        _scratchpadFocusNode.unfocus();
        _keyboardFocusNode.requestFocus();
      }
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final height = MediaQuery.sizeOf(sheetContext).height * 0.6;
        final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            bottomInset + AppSpacing.xl,
          ),
          child: SizedBox(
            height: height,
            child: FocusScratchpad(
              subject: subject,
              controller: _scratchpadController,
              focusNode: _scratchpadFocusNode,
              onClose: () => Navigator.of(sheetContext).pop(),
            ),
          ),
        );
      },
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _exitFocusMode();
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.space &&
        !_scratchpadFocusNode.hasFocus) {
      _toggleStartPause();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final timer = ref.watch(sessionTimerProvider);
    final notifier = ref.read(sessionTimerProvider.notifier);
    final now = ref.watch(timerNowProvider).asData?.value ?? DateTime.now();

    // Keep Pomodoro completion bell active inside Focus Mode.
    ref.listen<DateTime?>(pomodoroBellProvider, (previous, next) {
      if (next != null && next != previous && context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 8),
            content: const Row(
              children: <Widget>[
                Icon(Icons.notifications_active_rounded, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Focus session complete! Time for a 5-min break.',
                  ),
                ),
              ],
            ),
            action: SnackBarAction(
              label: 'SAVE',
              onPressed: _handleStopAndSave,
            ),
          ),
        );
      }
    });

    final displaySeconds = timer.displaySecondsAt(now);
    final progress = timer.progressAt(now);
    final isPomodoroDone = timer.isPomodoroCompleteAt(now);
    final isWide =
        MediaQuery.sizeOf(context).width >= AppSpacing.wideBreakpoint;
    final ringSize = isWide ? 300.0 : 248.0;

    final subtitle = (timer.linkedTaskTitle != null &&
            timer.linkedTaskTitle!.trim().isNotEmpty)
        ? '${timer.subject} · ${timer.linkedTaskTitle}'
        : timer.subject;

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        body: SafeArea(
          child: Row(
            children: <Widget>[
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    children: <Widget>[
                      // Top header bar
                      Row(
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.surface,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusPill),
                              border: Border.all(color: scheme.outline),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  timer.mode == StudyTimerMode.pomodoro
                                      ? Icons.hourglass_top_rounded
                                      : Icons.timer_outlined,
                                  size: 16,
                                  color: scheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  timer.mode == StudyTimerMode.pomodoro
                                      ? 'Pomodoro 25/5'
                                      : 'Stopwatch',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (timer.isActive) ...<Widget>[
                            const SizedBox(width: AppSpacing.sm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm + 2,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: (timer.isRunning
                                        ? scheme.primary
                                        : scheme.tertiary)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusPill,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: timer.isRunning
                                          ? scheme.primary
                                          : scheme.tertiary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    timer.isRunning ? 'Focusing' : 'Paused',
                                    style:
                                        theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: timer.isRunning
                                          ? scheme.primary
                                          : scheme.tertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const Spacer(),
                          MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _toggleScratchpad(isWide, timer.subject),
                              icon: Icon(
                                Icons.edit_note_rounded,
                                size: 18,
                                color: (_showDesktopScratchpad && isWide)
                                    ? scheme.primary
                                    : scheme.onSurface,
                              ),
                              label: const Text('Scratchpad'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: IconButton.outlined(
                              onPressed: _exitFocusMode,
                              icon: const Icon(Icons.fullscreen_exit_rounded),
                              tooltip: 'Exit Focus Mode (Esc)',
                            ),
                          ),
                        ],
                      ),

                      // Centered ring & controls
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                SizedBox(
                                  width: ringSize,
                                  height: ringSize,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: <Widget>[
                                      SizedBox(
                                        width: ringSize,
                                        height: ringSize,
                                        child: TweenAnimationBuilder<double>(
                                          tween: Tween<double>(
                                            begin: 0,
                                            end: progress,
                                          ),
                                          duration:
                                              const Duration(milliseconds: 350),
                                          builder: (context, value, _) {
                                            return CircularProgressIndicator(
                                              value: value,
                                              strokeWidth: 12,
                                              strokeCap: StrokeCap.round,
                                              backgroundColor: scheme
                                                  .surfaceContainerHighest
                                                  .withValues(alpha: 0.7),
                                              color: isPomodoroDone
                                                  ? scheme.secondary
                                                  : scheme.primary,
                                            );
                                          },
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(32),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            Text(
                                              DurationFormatter.formatClock(
                                                displaySeconds,
                                              ),
                                              style: theme
                                                  .textTheme.displayMedium
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 1.2,
                                                fontFeatures: const <FontFeature>[
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.sm,
                                            ),
                                            Text(
                                              isPomodoroDone
                                                  ? 'Focus complete!'
                                                  : subtitle,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                color: isPomodoroDone
                                                    ? scheme.primary
                                                    : scheme.onSurfaceVariant,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              textAlign: TextAlign.center,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xxl),
                                Wrap(
                                  spacing: AppSpacing.md,
                                  runSpacing: AppSpacing.sm,
                                  alignment: WrapAlignment.center,
                                  children: <Widget>[
                                    FilledButton.icon(
                                      onPressed: timer.isSaving
                                          ? null
                                          : _toggleStartPause,
                                      icon: Icon(
                                        timer.isRunning
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                      ),
                                      label: Text(
                                        timer.isRunning
                                            ? 'Pause'
                                            : (timer.isPaused
                                                ? 'Resume'
                                                : 'Start'),
                                      ),
                                    ),
                                    if (timer.isActive) ...<Widget>[
                                      OutlinedButton.icon(
                                        onPressed: timer.isSaving
                                            ? null
                                            : () => notifier.discard(),
                                        icon: const Icon(
                                          Icons.restart_alt_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Reset'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: timer.isSaving
                                            ? null
                                            : _handleStopAndSave,
                                        icon: timer.isSaving
                                            ? const SizedBox(
                                                width: 16,
                                                height: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.check_circle_outline_rounded,
                                                size: 18,
                                              ),
                                        label: Text(
                                          timer.isSaving
                                              ? 'Saving...'
                                              : 'Finish & Save',
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                if (isWide) ...<Widget>[
                                  const SizedBox(height: AppSpacing.md),
                                  Text(
                                    'Space to start/pause · Esc to exit',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Compact bottom Lo-Fi audio bar
                      const Center(child: FocusAudioBar()),
                    ],
                  ),
                ),
              ),

              // Slide-over Scratchpad panel on desktop/web
              if (isWide)
                AnimatedContainer(
                  duration: AppSpacing.animNormal,
                  curve: Curves.easeOutCubic,
                  width: _showDesktopScratchpad ? 360 : 0,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    border: Border(
                      left: _showDesktopScratchpad
                          ? BorderSide(color: scheme.outline)
                          : BorderSide.none,
                    ),
                  ),
                  child: _showDesktopScratchpad
                      ? Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: FocusScratchpad(
                            subject: timer.subject,
                            controller: _scratchpadController,
                            focusNode: _scratchpadFocusNode,
                            onClose: () {
                              setState(() => _showDesktopScratchpad = false);
                              _scratchpadFocusNode.unfocus();
                              _keyboardFocusNode.requestFocus();
                            },
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
