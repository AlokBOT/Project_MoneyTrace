/// MoneyTrace - Typography Styles
///
/// Bold, large, rounded sans-serif fonts per UI/UX specification.
/// Numbers and balances act as the primary visual focus.
/// Uses Google Fonts package to load Outfit typeface at runtime.
library;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTextStyles {
  AppTextStyles._(); // Prevent instantiation

  /// Font family — bold, rounded sans-serif
  static const String fontFamily = 'Outfit';

  /// Base TextStyle with Outfit — used as a foundation for all styles
  static TextStyle get _base => GoogleFonts.outfit();

  // ─── Display / Hero Numbers ────────────────────────────────────
  /// Massive balance display (e.g., ₹1,450 on dashboard header)
  static TextStyle get heroAmount => _base.copyWith(
        fontSize: 48,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        letterSpacing: -1.5,
        height: 1.1,
      );

  /// Large section totals
  static TextStyle get sectionAmount => _base.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        letterSpacing: -0.5,
      );

  // ─── Headings ──────────────────────────────────────────────────
  /// Screen title
  static TextStyle get heading1 => _base.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      );

  /// Section heading
  static TextStyle get heading2 => _base.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      );

  /// Card title
  static TextStyle get heading3 => _base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      );

  // ─── Body Text ─────────────────────────────────────────────────
  /// Primary body text
  static TextStyle get bodyLarge => _base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: AppColors.textPrimary,
      );

  /// Secondary/description text
  static TextStyle get bodySmall => _base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
      );

  /// Hint/placeholder text
  static TextStyle get caption => _base.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.textHint,
      );

  // ─── Special ───────────────────────────────────────────────────
  /// Participant amount in split view (inline numbers)
  static TextStyle get amountInline => _base.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      );

  /// Status label (Paid / Pending)
  static TextStyle get statusLabel => _base.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      );

  /// Button text
  static TextStyle get button => _base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      );
}
