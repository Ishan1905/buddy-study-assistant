import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../chatbot/presentation/providers/chat_providers.dart';
import '../../../dashboard/presentation/providers/timer_provider.dart';
import '../widgets/daily_goal_dialog.dart';
import '../widgets/profile_edit_dialog.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    final timer = ref.read(sessionTimerProvider);
    final timerNotifier = ref.read(sessionTimerProvider.notifier);

    if (timer.isActive) {
      final elapsed = timerNotifier.currentElapsedSeconds();
      final action = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Active study timer'),
          content: Text(
            'You have an active ${timer.subject} session '
            '(${DurationFormatter.formatClock(elapsed)}). '
            'Save it or discard it before signing out?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('cancel'),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('discard'),
              child: const Text('Discard & Logout'),
            ),
            if (elapsed >= AppConstants.minimumValidSessionSeconds)
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop('save'),
                child: const Text('Save & Logout'),
              ),
          ],
        ),
      );

      if (action == null || action == 'cancel') return;
      if (action == 'save') {
        await timerNotifier.stopAndSave();
      } else {
        await timerNotifier.discard();
      }
    } else {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Sign out?'),
          content: const Text('You can sign back in anytime to resume studying.'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Sign Out'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    await ref.read(authControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final profile = ref.watch(userProfileProvider).asData?.value;
    final authUser = ref.watch(authStateProvider).asData?.value;
    final themeMode = ref.watch(themeModeProvider);
    final aiService = ref.watch(aiServiceProvider);

    final email = profile?.email ?? authUser?.email ?? '';
    final emailPrefix =
        email.contains('@') ? email.substring(0, email.indexOf('@')) : '';
    final displayName = (profile != null && profile.displayName.trim().isNotEmpty)
        ? profile.displayName.trim()
        : (authUser?.displayName?.trim().isNotEmpty == true
            ? authUser!.displayName!.trim()
            : (emailPrefix.isNotEmpty ? emailPrefix : 'Student'));
    final dailyGoal =
        profile?.dailyGoalMinutes ?? AppConstants.defaultDailyGoalMinutes;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSpacing.maxSettingsWidth),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: <Widget>[
                AppCard(
                  child: Row(
                    children: <Widget>[
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: scheme.primaryContainer,
                        child: Text(
                          displayName.characters.first.toUpperCase(),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              displayName,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (email.isNotEmpty)
                              Text(
                                email,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () async {
                          final updated = await ProfileEditDialog.show(
                            context,
                            displayName,
                          );
                          if (updated == null) return;
                          final ok = await ref
                              .read(authControllerProvider.notifier)
                              .updateProfile(displayName: updated);
                          if (ok && context.mounted) {
                            AppSnackbar.showSuccess(
                              context,
                              'Display name updated.',
                            );
                          }
                        },
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Edit profile',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Column(
                    children: <Widget>[
                      ListTile(
                        leading: const Icon(Icons.flag_outlined),
                        title: const Text('Daily study goal'),
                        subtitle: Text(
                          DurationFormatter.formatMinutes(dailyGoal),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () async {
                          final updated = await DailyGoalDialog.show(
                            context,
                            dailyGoal,
                          );
                          if (updated == null) return;
                          final ok = await ref
                              .read(authControllerProvider.notifier)
                              .updateProfile(dailyGoalMinutes: updated);
                          if (ok && context.mounted) {
                            AppSnackbar.showSuccess(
                              context,
                              'Daily goal updated to ${DurationFormatter.formatMinutes(updated)}.',
                            );
                          }
                        },
                      ),
                      const Divider(),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                const Icon(Icons.palette_outlined, size: 22),
                                const SizedBox(width: AppSpacing.md),
                                Text(
                                  'Appearance',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 340),
                              child: SizedBox(
                                width: double.infinity,
                                child: SegmentedButton<ThemeMode>(
                                  showSelectedIcon: false,
                                  segments: const <ButtonSegment<ThemeMode>>[
                                    ButtonSegment<ThemeMode>(
                                      value: ThemeMode.system,
                                      label: Text('System'),
                                    ),
                                    ButtonSegment<ThemeMode>(
                                      value: ThemeMode.light,
                                      label: Text('Light'),
                                    ),
                                    ButtonSegment<ThemeMode>(
                                      value: ThemeMode.dark,
                                      label: Text('Dark'),
                                    ),
                                  ],
                                  selected: <ThemeMode>{themeMode},
                                  onSelectionChanged: (selection) async {
                                    final selected = selection.first;
                                    await ref
                                        .read(themeModeProvider.notifier)
                                        .setThemeMode(selected);
                                    await ref
                                        .read(authControllerProvider.notifier)
                                        .updateProfile(themeMode: selected.name);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  child: Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm + 2),
                        decoration: BoxDecoration(
                          color: (aiService.isConfigured
                                  ? AppColors.success
                                  : AppColors.warning)
                              .withValues(alpha: 0.14),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusSm),
                        ),
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          color: aiService.isConfigured
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'AI Tutor Backend',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              aiService.providerName,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm + 2,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (aiService.isConfigured
                                  ? AppColors.success
                                  : AppColors.warning)
                              .withValues(alpha: 0.14),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                        ),
                        child: Text(
                          aiService.isConfigured ? 'Ready' : 'Setup Needed',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: aiService.isConfigured
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                OutlinedButton.icon(
                  onPressed: () => _handleLogout(context, ref),
                  icon: Icon(Icons.logout_rounded, color: scheme.error),
                  label: Text(
                    'Sign Out',
                    style: TextStyle(color: scheme.error),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: scheme.error.withValues(alpha: 0.4)),
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
