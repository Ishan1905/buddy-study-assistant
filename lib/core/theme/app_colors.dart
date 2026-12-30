import 'package:flutter/material.dart';

/// Cohesive Light & Dark Material 3 palette tokens for BuDDy.
abstract final class AppColors {
  // Brand & accents
  static const Color primary = Color(0xFF4F46E5); // Indigo 600
  static const Color primaryDark = Color(0xFF2DD4BF); // Bright Mint / Cyan
  static const Color secondary = Color(0xFF0D9488); // Teal 600
  static const Color secondaryDark = Color(0xFF2DD4BF); // Bright Mint / Teal 400
  static const Color tertiary = Color(0xFFF59E0B); // Amber 500

  /// High-contrast deep navy/slate foreground used on bright mint/cyan fills.
  static const Color onAccentDark = Color(0xFF0B1220);

  // Semantic states
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Light surfaces
  static const Color lightBackground = Color(0xFFF5F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFEEF1F7);
  static const Color lightBorder = Color(0x140F172A); // ~8% slate
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);

  // Dark surfaces (subtle elevation relative to scaffold background)
  static const Color darkBackground = Color(0xFF0B0E17);
  static const Color darkSurface = Color(0xFF151A2B);
  static const Color darkSurfaceVariant = Color(0xFF1E253B);
  static const Color darkBorder = Color(0x0FFFFFFF); // Colors.white @ 0.06
  static const Color darkTextPrimary = Color(0xFFF3F4F6);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  /// Note color accent tags stored in Firestore as hex keys.
  static const Map<String, Color> noteTags = <String, Color>{
    'indigo': Color(0xFF6366F1),
    'teal': Color(0xFF14B8A6),
    'amber': Color(0xFFF59E0B),
    'rose': Color(0xFFF43F5E),
    'sky': Color(0xFF0EA5E9),
    'emerald': Color(0xFF10B981),
  };

  static Color noteColor(String tag) =>
      noteTags[tag] ?? noteTags['indigo']!;

  static Color priorityColor(String priority) => switch (priority) {
        'high' => error,
        'medium' => warning,
        _ => info,
      };
}
