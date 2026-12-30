/// Consistent spacing, border radius, layout width, and animation timing tokens.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 20;
  static const double radiusXl = 28;
  static const double radiusPill = 999;

  /// Responsive layout breakpoints and max widths.
  static const double wideBreakpoint = 900;
  static const double maxContentWidth = 1120;
  static const double maxChatWidth = 760;
  static const double maxSettingsWidth = 680;

  static const Duration animFast = Duration(milliseconds: 180);
  static const Duration animNormal = Duration(milliseconds: 280);
  static const Duration animSlow = Duration(milliseconds: 420);
}
