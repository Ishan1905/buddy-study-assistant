import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';

/// Modern starter prompt grid shown when the AI Tutor chat is empty.
class StarterPrompts extends StatelessWidget {
  const StarterPrompts({super.key, required this.onSelected});

  final ValueChanged<String> onSelected;

  static const List<({IconData icon, Color color, String title, String prompt})>
      _cards = <({IconData icon, Color color, String title, String prompt})>[
    (
      icon: Icons.account_tree_rounded,
      color: AppColors.primary,
      title: 'Explain a concept',
      prompt: 'Explain recursion simply with an example',
    ),
    (
      icon: Icons.bug_report_rounded,
      color: AppColors.secondary,
      title: 'Debug my code',
      prompt: 'Debug my C++ loop that skips the last element',
    ),
    (
      icon: Icons.event_note_rounded,
      color: AppColors.tertiary,
      title: 'Plan revision',
      prompt: 'Build a 2-hour revision plan for my exam',
    ),
    (
      icon: Icons.compare_arrows_rounded,
      color: Color(0xFF8B5CF6),
      title: 'Compare algorithms',
      prompt: 'Compare BFS and DFS with time complexity',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: AppSpacing.maxChatWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.28),
                  ),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 30,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Ask ${AppConstants.appName} anything',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Clear step-by-step explanations, concise code examples, '
                'edge cases, and personalized study plans.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxl),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 500 ? 2 : 1;
                  final itemWidth =
                      (constraints.maxWidth - AppSpacing.md * (cols - 1)) /
                          cols;
                  return Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: _cards.map((card) {
                      return SizedBox(
                        width: itemWidth,
                        child: Material(
                          color: scheme.surface,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusLg),
                          clipBehavior: Clip.antiAlias,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: InkWell(
                              onTap: () => onSelected(card.prompt),
                              hoverColor: scheme.primary.withValues(alpha: 0.06),
                              splashColor: scheme.primary.withValues(alpha: 0.1),
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusLg,
                                  ),
                                  border: Border.all(color: scheme.outline),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Container(
                                      padding: const EdgeInsets.all(
                                        AppSpacing.sm,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            card.color.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(
                                          AppSpacing.radiusSm,
                                        ),
                                      ),
                                      child: Icon(
                                        card.icon,
                                        size: 20,
                                        color: card.color,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            card.title,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            card.prompt,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(growable: false),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
