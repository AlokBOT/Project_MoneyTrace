/// MoneyTrace - App Color Constants
///
/// AMOLED-optimized flat design palette as per UI/UX specification.
/// Pure black background with high-contrast solid accent colors.
library;

import 'package:flutter/material.dart';

class AppColors {
  AppColors._(); // Prevent instantiation

  // ─── Backgrounds ───────────────────────────────────────────────
  /// Pure AMOLED black — primary scaffold background
  static const Color background = Color(0xFF000000);

  /// Dark charcoal — card/surface background
  static const Color surface = Color(0xFF1A1A1A);

  /// Slightly lighter surface for elevated cards
  static const Color surfaceElevated = Color(0xFF242424);

  // ─── Accent Colors ─────────────────────────────────────────────
  /// Sharp lime green — "Paid" status, incoming money, positive actions
  static const Color accentGreen = Color(0xFF76FF03);

  /// Bright FAB / primary action color
  static const Color primaryAction = Color(0xFF448AFF);

  /// Crisp red — overdue, errors, validation failures
  static const Color error = Color(0xFFFF1744);

  /// Amber warning — pending states
  static const Color pending = Color(0xFFFFAB00);

  // ─── Typography Colors ─────────────────────────────────────────
  /// Pure white — primary text, large numbers
  static const Color textPrimary = Color(0xFFFFFFFF);

  /// Light grey — secondary text, descriptions
  static const Color textSecondary = Color(0xFF9E9E9E);

  /// Dimmed grey — hints, placeholders
  static const Color textHint = Color(0xFF616161);

  // ─── Miscellaneous ─────────────────────────────────────────────
  /// Divider lines on dark surfaces
  static const Color divider = Color(0xFF2C2C2C);

  /// Locked icon / padlock accent
  static const Color locked = Color(0xFFFFD600);
}
