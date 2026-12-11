import 'package:flutter/material.dart';

/// EMS colour system.
///
/// One navy family for structure, one paper family for surfaces, one brass
/// accent used only where the eye should land, plus four semantic status inks.
/// The `*Tint` constants are pre-mixed so they can be used inside `const`
/// widgets without losing the palette.
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------- navy ---
  /// Darkest navy: splash, pressed states, icon tile shadows.
  static const navyDeep = Color(0xFF071322);

  /// Brand navy. Hero panels, primary actions, active navigation.
  static const primary = Color(0xFF0E2544);

  /// Deeper partner for gradients.
  static const primaryDark = Color(0xFF071322);

  /// Lifted partner for gradients and hover surfaces.
  static const primaryLight = Color(0xFF1D4472);

  /// Steel blue: data accents, secondary icons, chart strokes.
  static const secondary = Color(0xFF2F5F94);

  // --------------------------------------------------------------- brass ---
  /// The single warm accent. Rules, key figures, active markers.
  static const accent = Color(0xFFC8A15A);
  static const accentDeep = Color(0xFFA98342);
  static const accentOnNavy = Color(0xFFD8B678);

  // --------------------------------------------------------------- paper ---
  static const bg = Color(0xFFF4F6F9);
  static const bgTop = Color(0xFFF9FBFD);
  static const bgBottom = Color(0xFFEDF1F7);
  static const card = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF1F4F9);

  // ---------------------------------------------------------------- ink ---
  static const ink = Color(0xFF0B1B2E);
  static const inkSoft = Color(0xFF33475F);
  static const grey = Color(0xFF6B7A90);
  static const lightGrey = Color(0xFFE3E8EF);
  static const line = Color(0xFFE3E8EF);

  // ------------------------------------------------------------- status ---
  static const success = Color(0xFF1F7A57);
  static const warning = Color(0xFFB87514);
  static const danger = Color(0xFFA8322D);
  static const info = Color(0xFF2F6FA8);

  // -------------------------------------------------------------- tints ---
  static const primaryTint06 = Color(0x0F0E2544);
  static const primaryTint10 = Color(0x1A0E2544);
  static const primaryTint16 = Color(0x290E2544);
  static const accentTint = Color(0x1FC8A15A);
  static const successTint = Color(0x1F1F7A57);
  static const warningTint = Color(0x1FB87514);
  static const dangerTint = Color(0x1FA8322D);
  static const infoTint = Color(0x1F2F6FA8);
  static const secondaryTint = Color(0x1F2F5F94);

  // ------------------------------------------------------------- legacy ---
  /// Kept so older screens keep resolving while they are migrated.
  static const splash = primary;
  static const blue = Color(0xFF2F6FA8);
}
