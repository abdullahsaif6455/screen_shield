import 'package:flutter/material.dart';

/// The Screen Shield palette.
///
/// Identity: warm "protective light" (amber/honey gold) reading against a
/// deep, slightly-cool ink in the dark theme, and against warm paper in the
/// light theme. Amber is the domain signal here — physical privacy filters and
/// night-light modes are amber — so it stays the single accent and is used with
/// restraint (active/selected/running states), never as chrome.
///
/// These are raw palette values. [AppTheme] assembles them into the two
/// [ColorScheme]s; screens should read colour from the theme, not from here.
class AppColors {
  AppColors._();

  // ---- Brand: protective amber -------------------------------------------
  /// Primary accent in the dark theme (light enough to sit on ink).
  static const Color amber = Color(0xFFFFC15A);

  /// Slightly hotter amber for solid fills / running indicators.
  static const Color amberBright = Color(0xFFFFB020);

  /// Deep gold — used for amber text/icons on light surfaces (passes contrast).
  static const Color amberDeep = Color(0xFFB07400);

  /// Ink-brown that sits on top of an amber fill.
  static const Color onAmber = Color(0xFF2A1D00);

  // ---- Semantic accents (shared intent, tuned per theme below) -----------
  static const Color successDark = Color(0xFF7FDBA4);
  static const Color successLight = Color(0xFF1E7A4D);

  // ================= DARK THEME (primary identity) ========================
  /// Scaffold background — deepest ink, faintly cool so warm amber pops.
  static const Color darkBackground = Color(0xFF0B0B0F);
  static const Color darkSurfaceLowest = Color(0xFF101015);
  static const Color darkSurfaceLow = Color(0xFF15151B);
  static const Color darkSurface = Color(0xFF17171E);
  static const Color darkSurfaceHigh = Color(0xFF1F1F27);
  static const Color darkSurfaceHighest = Color(0xFF262630);
  static const Color darkOnSurface = Color(0xFFECEBF1);
  static const Color darkOnSurfaceVariant = Color(0xFFAEADBB);
  static const Color darkBorder = Color(0xFF2B2B35);
  static const Color darkBorderStrong = Color(0xFF3C3C48);
  static const Color darkOutline = Color(0xFF6E6E7C);

  static const Color darkPrimaryContainer = Color(0xFF4A3600);
  static const Color darkOnPrimaryContainer = Color(0xFFFFE0A6);

  static const Color darkSecondary = Color(0xFFA8C6D8);
  static const Color darkOnSecondary = Color(0xFF0E2530);
  static const Color darkSecondaryContainer = Color(0xFF223744);
  static const Color darkOnSecondaryContainer = Color(0xFFC7E3F3);

  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkOnError = Color(0xFF690005);
  static const Color darkErrorContainer = Color(0xFF93000A);
  static const Color darkOnErrorContainer = Color(0xFFFFDAD6);

  // ================= LIGHT THEME ==========================================
  /// Warm paper background so the amber identity carries into daylight.
  static const Color lightBackground = Color(0xFFF6F4EF);
  static const Color lightSurfaceLowest = Color(0xFFFFFFFF);
  static const Color lightSurfaceLow = Color(0xFFFCFBF8);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceHigh = Color(0xFFF1EFE9);
  static const Color lightSurfaceHighest = Color(0xFFEAE7E0);
  static const Color lightOnSurface = Color(0xFF1B1B1F);
  static const Color lightOnSurfaceVariant = Color(0xFF585862);
  static const Color lightBorder = Color(0xFFE4E1D9);
  static const Color lightBorderStrong = Color(0xFFCFCBC1);
  static const Color lightOutline = Color(0xFF7A7A85);

  static const Color lightPrimaryContainer = Color(0xFFFFE3B0);
  static const Color lightOnPrimaryContainer = Color(0xFF4A3600);

  static const Color lightSecondary = Color(0xFF3F6376);
  static const Color lightOnSecondary = Color(0xFFFFFFFF);
  static const Color lightSecondaryContainer = Color(0xFFC7E3F3);
  static const Color lightOnSecondaryContainer = Color(0xFF12313F);

  static const Color lightError = Color(0xFFBA1A1A);
  static const Color lightOnError = Color(0xFFFFFFFF);
  static const Color lightErrorContainer = Color(0xFFFFDAD6);
  static const Color lightOnErrorContainer = Color(0xFF410002);
}
