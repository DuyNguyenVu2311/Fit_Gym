import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// Light set of the shared Fit_Gym v4 tokens (docs/design/v4/BO_MAU.md).
/// Two cool muted grounds (#F2F4F7, #E5E9F0) and one deep teal accent (#0F766E).
/// Plate colors are for data (muscle maps, charts) only, never for chrome.
class FitColors {
  const FitColors._();

  static const bg = Color(0xFFF2F4F7);
  static const card = Color(0xFFFFFFFF);
  static const raised = Color(0xFFE5E9F0);
  static const line = Color(0xFFCBD5E1);
  // Input outlines need 3:1 against card and page (WCAG 1.4.11); `line` is for dividers only.
  static const fieldLine = Color(0xFF64748B);
  static const t1 = Color(0xFF0F172A);
  static const t2 = Color(0xFF475569);
  static const t3 = Color(0xFF526073);
  static const accent = Color(0xFF0F766E);
  static const accentPressed = Color(0xFF115E59);
  static const onAccent = Color(0xFFFFFFFF);
  static const negative = Color(0xFFB91C1C);
  static const negativeSoft = Color(0xFFFEE2E2);
  static const positive = Color(0xFF166534);
  // Soft grounds for status chips and calendar marks.
  static const accentSoft = Color(0xFFD9F3EF);
  static const positiveSoft = Color(0xFFE3F3E8);
  static const warn = Color(0xFFA14A08);
  static const warnSoft = Color(0xFFFDF0DC);
  static const plateRed = Color(0xFFD63B12);
  static const plateBlue = Color(0xFF2563EB);
  static const plateYellow = Color(0xFFF2B200);
  static const plateGreen = Color(0xFF16A34A);
  static const plateOff = Color(0xFFE4E0D7);
  // Muted text on dark #0F172A surfaces.
  static const onDarkMuted = Color(0xFFCBD5E1);
  static const onDarkFaint = Color(0xFF94A3B8);
}

class FitText {
  const FitText._();

  static const ui = 'BeVietnamPro';
  static const numbers = 'BarlowCondensed';

  static const _base = TextStyle(fontFamily: ui, color: FitColors.t1);

  static TextStyle get title28 => _base.copyWith(
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w500,
  );
  static TextStyle get title22 => _base.copyWith(
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w500,
  );
  static TextStyle get section15 => _base.copyWith(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w500,
  );
  static TextStyle get body15 => _base.copyWith(
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w400,
  );
  static TextStyle get body14 => _base.copyWith(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: FitColors.t2,
  );
  static TextStyle get caption13 => _base.copyWith(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    color: FitColors.t2,
  );
  static TextStyle get label12 => _base.copyWith(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: FitColors.t3,
  );

  static TextStyle number(double size, {Color? color}) => TextStyle(
    fontFamily: numbers,
    fontSize: size,
    height: 1,
    fontWeight: FontWeight.w600,
    color: color ?? FitColors.t1,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

class FitMotion {
  const FitMotion._();

  static const curve = Cubic(0.22, 1, 0.36, 1);
  static const press = Duration(milliseconds: 150);
  static const enter = Duration(milliseconds: 300);
}

class FitRadius {
  const FitRadius._();

  static const card = 16.0;
  static const button = 12.0;
  static const control = 10.0;
  static const chip = 8.0;
  static const input = 4.0;
  static const pill = 999.0;
}
