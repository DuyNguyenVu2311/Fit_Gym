import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// Colors from docs/superpowers/specs/2026-11-30-app-redesign-design.md §5.
/// Plate colors are for data (muscle maps, charts) only, never for chrome.
class FitColors {
  const FitColors._();

  static const bg = Color(0xFFF7F5F0);
  static const card = Color(0xFFFFFFFF);
  static const raised = Color(0xFFEFECE5);
  static const line = Color(0x141A1A17); // t1 at 8%
  static const t1 = Color(0xFF1A1A17);
  static const t2 = Color(0xFF55524B);
  static const t3 = Color(0xFF78746B);
  static const accent = Color(0xFFD63B12);
  static const onAccent = Color(0xFFFFFFFF);
  static const negative = Color(0xFFDC2626);
  static const positive = Color(0xFF16A34A);
  // Soft grounds for status chips and calendar marks (v3).
  static const accentSoft = Color(0xFFFBE7E0);
  static const positiveSoft = Color(0xFFE3F3E8);
  static const warn = Color(0xFFB45309);
  static const warnSoft = Color(0xFFFDF0DC);
  static const plateRed = Color(0xFFD63B12);
  static const plateBlue = Color(0xFF2563EB);
  static const plateYellow = Color(0xFFF2B200);
  static const plateGreen = Color(0xFF16A34A);
  static const plateOff = Color(0xFFE4E0D7);
  // Muted text on the dark "today" card.
  static const onDarkMuted = Color(0xFFBDB8AD);
  static const onDarkFaint = Color(0xFF8F8A7F);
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
}
