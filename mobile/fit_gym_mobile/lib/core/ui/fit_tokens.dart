import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// Shared Fit_Gym Cobalt Athletic tokens (WCAG AA >= 4.5:1).
/// Cool-slate gym neutrals (#F6F8FB, #0B1120) and Cobalt Blue (#1D4ED8 / #38BDF8) accent.
/// Plate colors are for data (muscle maps, charts) only, never for chrome.
class FitColors {
  const FitColors._();

  static const bg = Color(0xFFF6F8FB);
  static const card = Color(0xFFFFFFFF);
  static const raised = Color(0xFFEDF1F7);
  static const line = Color(0xFFDCE3ED);
  // Input outlines need 3:1 against card and page (WCAG 1.4.11); `line` is for dividers only.
  static const fieldLine = Color(0xFF526075);
  static const t1 = Color(0xFF0F172A);
  static const t2 = Color(0xFF475569);
  static const t3 = Color(0xFF64748B);

  // Dark surfaces (login, hero bands, featured dark cards).
  static const darkBg = Color(0xFF0B1120);
  static const darkCard = Color(0xFF111827);
  static const darkInput = Color(0xFF1E293B);
  static const darkLine = Color(0xFF263348);
  static const onDark = Color(0xFFF8FAFC);
  static const onDarkMuted = Color(0xFF94A3B8);
  static const onDarkFaint = Color(0xFF64748B);

  // Bright Cobalt-Sky accent for dark-surface CTAs & highlights (10.1:1 on darkBg).
  static const volt = Color(0xFF38BDF8);
  static const voltPressed = Color(0xFF0EA5E9);
  static const onVolt = Color(0xFF0B1120);

  // Light-surface Cobalt accent (WCAG AA 6.7:1 on white) for primary buttons, active tabs & ink.
  static const accent = Color(0xFF1D4ED8);
  static const accentPressed = Color(0xFF1E40AF);
  static const onAccent = Color(0xFFFFFFFF);
  static const accentSoft = Color(0xFFDBEAFE);

  static const negative = Color(0xFFDC2626);
  static const negativeSoft = Color(0xFFFEE2E2);
  static const positive = Color(0xFF059669);
  static const positiveSoft = Color(0xFFD1FAE5);
  static const warn = Color(0xFFB45309);
  static const warnSoft = Color(0xFFFEF3C7);

  static const plateRed = Color(0xFFD63B12);
  static const plateBlue = Color(0xFF2563EB);
  static const plateYellow = Color(0xFFF2B200);
  static const plateGreen = Color(0xFF16A34A);
  static const plateOff = Color(0xFFDCE3ED);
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
