import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Shared snackbar helpers for consistent user feedback and Undo actions.
abstract final class AppSnackbar {
  static void showSuccess(BuildContext context, String message) {
    _show(context, message, icon: Icons.check_circle_outline_rounded, color: AppColors.success);
  }

  static void showError(BuildContext context, String message) {
    _show(context, message, icon: Icons.error_outline_rounded, color: AppColors.error);
  }

  static void showInfo(BuildContext context, String message) {
    _show(context, message, icon: Icons.info_outline_rounded, color: AppColors.info);
  }

  static void showUndo(
    BuildContext context, {
    required String message,
    required VoidCallback onUndo,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: onUndo,
        ),
      ),
    );
  }

  static void _show(
    BuildContext context,
    String message, {
    required IconData icon,
    required Color color,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: <Widget>[
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}
