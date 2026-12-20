import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// Shared Fit_Gym Volt Track tokens (docs/design/demo_1912/index.html).
/// Warm-slate gym neutrals (#F4F5F2, #0B0D10) and volt lime (#C6F432) accent.
/// Plate colors are for data (muscle maps, charts) only, never for chrome.
class FitColors {
  const FitColors._();

  static const bg = Color(0xFFF4F5F2);
  static const card = Color(0xFFFFFFFF);
  static const raised = Color(0xFFEAECE7);
  static const line = Color(0xFFDCDDDA);
  // Input outlines need 3:1 against card and page (WCAG 1.4.11); `line` is for dividers only.
  static const fieldLine = Color(0xFF5B636E);
  static const t1 = Color(0xFF111418);
  static const t2 = Color(0xFF4B525C);
  static const t3 = Color(0xFF5B636E);

  // Dark surfaces (login, hero bands, tab bar, featured dark cards).
  static const darkBg = Color(0xFF0B0D10);
  static const darkCard = Color(0xFF14181F);
  static const darkInput = Color(0xFF1B212B);
  static const darkLine = Color(0xFF262E3B);
  static const onDark = Color(0xFFF5F7F4);
  static const onDarkMuted = Color(0xFFA1A9B3);
  static const onDarkFaint = Color(0xFF8B949E);

  // Volt accent for primary CTAs and dark-surface highlights.
  static const volt = Color(0xFFC6F432);
  static const voltPressed = Color(0xFFB4E122);
  static const onVolt = Color(0xFF0B0D10);

  // Light-surface accent (WCAG AA 8.73:1 on white) for text/icons on light cards.
  static const accent = Color(0xFF365314);
  static const accentPressed = Color(0xFF2A4110);
  static const onAccent = Color(0xFFFFFFFF);
  static const accentSoft = Color(0xFFECF8BF);

  static const negative = Color(0xFFB91C1C);
  static const negativeSoft = Color(0xFFFEE2E2);
  static const positive = Color(0xFF166534);
  static const positiveSoft = Color(0xFFDCFCE7);
  static const warn = Color(0xFF9A3412);
  static const warnSoft = Color(0xFFFFEDD5);

  static const plateRed = Color(0xFFD63B12);
  static const plateBlue = Color(0xFF2563EB);
  static const plateYellow = Color(0xFFF2B200);
  static const plateGreen = Color(0xFF16A34A);
  static const plateOff = Color(0xFFDCDDDA);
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
