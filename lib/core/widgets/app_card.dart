import 'package:flutter/material.dart';

import '../constants/app_spacing.dart';

/// Reusable Material 3 container card with subtle border, desktop click cursor,
/// and hover tinting when interactive.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.color,
    this.borderColor,
    this.radius = AppSpacing.radiusLg,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final effectiveRadius = BorderRadius.circular(radius);

    return Material(
      color: color ?? scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: effectiveRadius,
        side: BorderSide(color: borderColor ?? scheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : MouseRegion(
              cursor: SystemMouseCursors.click,
              child: InkWell(
                onTap: onTap,
                hoverColor: scheme.primary.withValues(alpha: 0.06),
                splashColor: scheme.primary.withValues(alpha: 0.1),
                borderRadius: effectiveRadius,
                child: Padding(padding: padding, child: child),
              ),
            ),
    );
  }
}
