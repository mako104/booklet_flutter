import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Цвета из Color.kt
const Color kBlack = Color(0xFF000000);
const Color kWhite = Color(0xFFFFFFFF);
const Color kGrey = Color(0xFF8A8A8A);
const Color kLightGrey = Color(0xFFF1F1F1);
const Color kDarkGrey = Color(0xFF1F1F1F);
const Color kAccent = Color(0xFF585363);
const Color kDarkAccent = Color(0xFF232628);

// Схемы Theme.kt (+ значения по умолчанию Material 3 из Compose для остальных ролей)
const ColorScheme _light = ColorScheme(
  brightness: Brightness.light,
  primary: kAccent,
  onPrimary: kWhite,
  primaryContainer: Color(0xFFEADDFF),
  onPrimaryContainer: Color(0xFF21005D),
  secondary: Color(0xFF625B71),
  onSecondary: kWhite,
  secondaryContainer: Color(0xFFE8DEF8),
  onSecondaryContainer: Color(0xFF1D192B),
  tertiary: Color(0xFF7D5260),
  onTertiary: kWhite,
  error: Color(0xFFB3261E),
  onError: kWhite,
  surface: kWhite,
  onSurface: kBlack,
  onSurfaceVariant: kGrey,
  outline: Color(0xFF79747E),
  outlineVariant: Color(0xFFCAC4D0),
  surfaceContainer: Color(0xFFF3EDF7),
  surfaceContainerHighest: Color(0xFFE6E0E9),
);

const ColorScheme _dark = ColorScheme(
  brightness: Brightness.dark,
  primary: kDarkAccent,
  onPrimary: kWhite,
  primaryContainer: Color(0xFF4F378B),
  onPrimaryContainer: Color(0xFFEADDFF),
  secondary: Color(0xFFCCC2DC),
  onSecondary: Color(0xFF332D41),
  secondaryContainer: Color(0xFF4A4458),
  onSecondaryContainer: Color(0xFFE8DEF8),
  tertiary: Color(0xFFEFB8C8),
  onTertiary: Color(0xFF492532),
  error: Color(0xFFF2B8B5),
  onError: Color(0xFF601410),
  surface: kDarkGrey,
  onSurface: kWhite,
  onSurfaceVariant: kWhite,
  outline: Color(0xFF938F99),
  outlineVariant: Color(0xFF49454F),
  surfaceContainer: Color(0xFF211F26),
  surfaceContainerHighest: Color(0xFF36343B),
);

/// Цвет фона Scaffold (background в Compose-схеме)
Color scaffoldBg(bool dark) => dark ? kBlack : kLightGrey;

ThemeData buildTheme(bool dark) {
  final cs = dark ? _dark : _light;
  final base = ThemeData(useMaterial3: true, colorScheme: cs, brightness: cs.brightness);
  final textTheme = base.textTheme.apply(bodyColor: cs.onSurface, displayColor: cs.onSurface);
  return base.copyWith(
    scaffoldBackgroundColor: scaffoldBg(dark),
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: cs.surface,
      foregroundColor: cs.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: textTheme.titleLarge,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: cs.surface,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cs.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      indicatorColor: cs.secondaryContainer,
      height: 80,
    ),
  );
}
