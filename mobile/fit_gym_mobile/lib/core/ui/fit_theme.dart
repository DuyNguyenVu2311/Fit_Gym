import 'package:flutter/material.dart';

import 'fit_effects.dart';
import 'fit_tokens.dart';

ThemeData buildFitTheme() {
  const scheme = ColorScheme.light(
    primary: FitColors.accent,
    onPrimary: FitColors.onAccent,
    secondary: FitColors.t1,
    onSecondary: Colors.white,
    surface: FitColors.card,
    onSurface: FitColors.t1,
    error: FitColors.negative,
    outline: FitColors.line,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: FitText.ui,
  );
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(FitRadius.input),
    borderSide: BorderSide(color: c, width: w),
  );
  return base.copyWith(
    scaffoldBackgroundColor: FitColors.bg,
    splashFactory: NoSplash.splashFactory,
    pageTransitionsTheme: fitPageTransitionsTheme(),
    textTheme: base.textTheme.apply(
      bodyColor: FitColors.t1,
      displayColor: FitColors.t1,
    ),
    dividerTheme: const DividerThemeData(
      color: FitColors.line,
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: FitColors.accent,
    ),
    // Shared tokens: chips are pills (the M3 default is an 8 px rectangle).
    chipTheme: const ChipThemeData(shape: StadiumBorder()),
    appBarTheme: const AppBarTheme(
      backgroundColor: FitColors.bg,
      foregroundColor: FitColors.t1,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: FitColors.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      labelStyle: FitText.body14,
      hintStyle: FitText.body14.copyWith(color: FitColors.t3),
      errorStyle: FitText.caption13.copyWith(color: FitColors.negative),
      border: border(FitColors.fieldLine),
      enabledBorder: border(FitColors.fieldLine),
      focusedBorder: border(FitColors.accent, 1.5),
      errorBorder: border(FitColors.negative),
      focusedErrorBorder: border(FitColors.negative, 1.5),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: FitColors.t1,
      contentTextStyle: FitText.body14.copyWith(color: Colors.white),
      behavior: SnackBarBehavior.floating,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: FitColors.card,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
  );
}
