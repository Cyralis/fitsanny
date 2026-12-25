import 'package:flutter/material.dart';

/// Spacing, radius and shadow tokens shared by every screen.
/// Colors live in the light and dark [ColorScheme]s below; the app follows the
/// system brightness (no manual toggle).
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
}

abstract final class AppRadius {
  static const double sm = 6;
  static const double md = 10;
  static const double lg = 14;
}

abstract final class AppShadows {
  /// `shadow-soft`: only for what floats above the page (open menus, dialogs,
  /// snackbars, the floating button). Cards, bars and buttons have no shadow.
  static const List<BoxShadow> soft = [
    BoxShadow(color: Color(0x1F18181B), offset: Offset(0, 8), blurRadius: 24),
  ];

  /// Dark variant of [soft]: black at a higher alpha, since a violet-grey
  /// shadow is invisible on dark surfaces.
  static const List<BoxShadow> softDark = [
    BoxShadow(color: Color(0x99000000), offset: Offset(0, 8), blurRadius: 24),
  ];

  /// The shadow that fits [brightness].
  static List<BoxShadow> of(Brightness brightness) =>
      brightness == Brightness.dark ? softDark : soft;
}

/// Tint Material uses for its own elevation shadow on floating parts. Material
/// cannot take [AppShadows.soft] directly, so this approximates it.
const Color _elevationShadow = Color(0x5218181B);
const Color _darkElevationShadow = Color(0x99000000);

const Color _background = Color(0xFFF7F7F8);
const Color _darkBackground = Color(0xFF0F0F11);

const ColorScheme _colors = ColorScheme.light(
  primary: Color(0xFF553C9A),
  onPrimary: Colors.white,
  primaryContainer: Color(0xFFECE8F7),
  onPrimaryContainer: Color(0xFF3B2875),
  secondary: Color(0xFF3F3F46),
  onSecondary: Colors.white,
  secondaryContainer: Color(0xFFF0EFF4),
  onSecondaryContainer: Color(0xFF3F3F46),
  error: Color(0xFFB42318),
  onError: Colors.white,
  errorContainer: Color(0xFFFDE8E6),
  onErrorContainer: Color(0xFF8F1D14),
  surface: Colors.white,
  onSurface: Color(0xFF18181B),
  onSurfaceVariant: Color(0xFF5A5A65),
  surfaceContainerLow: Color(0xFFF4F4F5),
  surfaceContainerHigh: Color(0xFFE9E9EC),
  outline: Color(0xFF85858F),
  outlineVariant: Color(0xFFE2E2E6),
  inverseSurface: Color(0xFF27272A),
  onInverseSurface: Color(0xFFFAFAFA),
  shadow: _elevationShadow,
  surfaceTint: Colors.transparent,
);

/// Dark tokens from the design proposal (palette C, same as proposal A §2).
const ColorScheme _darkColors = ColorScheme.dark(
  primary: Color(0xFFBDA8F2),
  onPrimary: Color(0xFF25174D),
  primaryContainer: Color(0xFF3B2875),
  onPrimaryContainer: Color(0xFFE9E2FB),
  secondary: Color(0xFFD4D4D8),
  onSecondary: Color(0xFF18181B),
  secondaryContainer: Color(0xFF2D2D32),
  onSecondaryContainer: Color(0xFFD4D4D8),
  error: Color(0xFFF1857B),
  onError: Color(0xFF4A0F0A),
  errorContainer: Color(0xFF5B1C16),
  onErrorContainer: Color(0xFFFBD5D1),
  surface: Color(0xFF18181B),
  onSurface: Color(0xFFF4F4F5),
  onSurfaceVariant: Color(0xFFA9A9B4),
  surfaceContainerLow: Color(0xFF202024),
  surfaceContainerHigh: Color(0xFF2D2D32),
  outline: Color(0xFF8B8B96),
  outlineVariant: Color(0xFF34343A),
  inverseSurface: Color(0xFFE4E4E7),
  onInverseSurface: Color(0xFF18181B),
  shadow: _darkElevationShadow,
  surfaceTint: Colors.transparent,
);

TextStyle _style(
  double size,
  FontWeight weight,
  double height, [
  double letterSpacing = 0,
]) => TextStyle(
  fontFamily: 'Roboto',
  fontSize: size,
  fontWeight: weight,
  height: height,
  letterSpacing: letterSpacing,
  // Figures of equal width wherever numbers change or line up.
  fontFeatures: const [FontFeature.tabularFigures()],
);

final TextTheme _text = TextTheme(
  headlineMedium: _style(24, FontWeight.w600, 1.3, -0.3),
  headlineSmall: _style(18, FontWeight.w600, 1.35, -0.1),
  titleLarge: _style(18, FontWeight.w600, 1.35, -0.1),
  titleMedium: _style(16, FontWeight.w500, 1.5),
  bodyLarge: _style(16, FontWeight.w400, 1.5),
  bodyMedium: _style(14, FontWeight.w400, 1.45),
  bodySmall: _style(12, FontWeight.w400, 1.35),
  labelLarge: _style(14, FontWeight.w500, 1.45),
  labelMedium: _style(13, FontWeight.w500, 1.4),
  labelSmall: _style(11, FontWeight.w500, 1.45, 0.2),
);

RoundedRectangleBorder _shape(double radius, [Color? border]) =>
    RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: border == null ? BorderSide.none : BorderSide(color: border),
    );

OutlineInputBorder _fieldBorder(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: color, width: width),
    );

InputDecorationTheme _fields(ColorScheme colors, TextTheme text) =>
    InputDecorationTheme(
      filled: true,
      fillColor: colors.surface,
      contentPadding: const EdgeInsets.all(12),
      hintStyle: text.bodyLarge!.copyWith(color: colors.onSurfaceVariant),
      errorStyle: text.bodySmall!.copyWith(color: colors.error),
      suffixIconColor: colors.onSurfaceVariant,
      border: _fieldBorder(colors.outline),
      enabledBorder: _fieldBorder(colors.outline),
      focusedBorder: _fieldBorder(colors.primary, 2),
      errorBorder: _fieldBorder(colors.error, 2),
      focusedErrorBorder: _fieldBorder(colors.error, 2),
    );

const Size _buttonSize = Size(64, 48);

ThemeData _buildTheme(ColorScheme colors, Color background) {
  // Dark text follows the scheme; light keeps the Material default it ships
  // with.
  final text = colors.brightness == Brightness.dark
      ? _text.apply(bodyColor: colors.onSurface, displayColor: colors.onSurface)
      : _text;
  final fields = _fields(colors, text);
  return ThemeData(
    colorScheme: colors,
    useMaterial3: true,
    textTheme: text,
    scaffoldBackgroundColor: background,
    dividerColor: colors.outlineVariant,
    dividerTheme: DividerThemeData(
      color: colors.outlineVariant,
      space: 1,
      thickness: 1,
    ),
    appBarTheme: AppBarTheme(
      toolbarHeight: 56,
      backgroundColor: background,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge!.copyWith(color: colors.onSurface),
      iconTheme: IconThemeData(size: 22, color: colors.onSurfaceVariant),
      actionsIconTheme: IconThemeData(size: 22, color: colors.onSurfaceVariant),
    ),
    cardTheme: CardThemeData(
      color: colors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: _shape(AppRadius.lg, colors.outlineVariant),
    ),
    listTileTheme: ListTileThemeData(
      minTileHeight: 64,
      titleTextStyle: text.titleMedium!.copyWith(color: colors.onSurface),
      subtitleTextStyle: text.bodyMedium!.copyWith(
        color: colors.onSurfaceVariant,
      ),
      iconColor: colors.onSurfaceVariant,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      titleTextStyle: text.headlineSmall!.copyWith(color: colors.onSurface),
      contentTextStyle: text.bodyMedium!.copyWith(color: colors.onSurface),
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      shape: _shape(AppRadius.lg),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: colors.surface,
      shape: _shape(AppRadius.lg),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      elevation: 0,
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      indicatorColor: colors.primaryContainer,
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected)
              ? colors.onPrimaryContainer
              : colors.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => text.labelSmall!.copyWith(
          letterSpacing: 0,
          color: states.contains(WidgetState.selected)
              ? colors.primary
              : colors.onSurfaceVariant,
        ),
      ),
    ),
    inputDecorationTheme: fields,
    searchBarTheme: SearchBarThemeData(
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: WidgetStatePropertyAll(colors.surface),
      side: WidgetStatePropertyAll(BorderSide(color: colors.outline)),
      shape: WidgetStatePropertyAll(_shape(AppRadius.md)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12),
      ),
      constraints: const BoxConstraints(minHeight: 48),
      textStyle: WidgetStatePropertyAll(text.bodyLarge),
      hintStyle: WidgetStatePropertyAll(
        text.bodyLarge!.copyWith(color: colors.onSurfaceVariant),
      ),
    ),
    searchViewTheme: SearchViewThemeData(
      backgroundColor: colors.surface,
      dividerColor: colors.outlineVariant,
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: text.titleMedium!.copyWith(color: colors.onSurface),
      inputDecorationTheme: fields.copyWith(
        constraints: const BoxConstraints.tightFor(height: 48),
      ),
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(colors.surface),
        elevation: const WidgetStatePropertyAll(8),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(AppSpacing.xs)),
        shape: WidgetStatePropertyAll(
          _shape(AppRadius.md, colors.outlineVariant),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: _buttonSize,
        iconSize: 18,
        elevation: 0,
        textStyle: text.labelLarge,
        shape: _shape(AppRadius.md),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            minimumSize: _buttonSize,
            iconSize: 18,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            backgroundColor: colors.surface,
            foregroundColor: colors.onSurface,
            textStyle: text.labelLarge,
            side: BorderSide(color: colors.outline),
            shape: _shape(AppRadius.md),
          ).copyWith(
            overlayColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.pressed)
                  ? colors.surfaceContainerLow
                  : null,
            ),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: _buttonSize,
        iconSize: 18,
        textStyle: text.labelLarge,
        shape: _shape(AppRadius.md),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        iconSize: 22,
        minimumSize: const Size.square(40),
        shape: _shape(AppRadius.md),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
      elevation: 6,
      highlightElevation: 6,
      sizeConstraints: BoxConstraints.tight(const Size.square(56)),
      shape: _shape(AppRadius.lg),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: colors.inverseSurface,
      // inversePrimary is not in the palette.
      actionTextColor: colors.onInverseSurface,
      elevation: 6,
      insetPadding: const EdgeInsets.all(AppSpacing.md),
      contentTextStyle: text.bodyMedium!.copyWith(
        color: colors.onInverseSurface,
      ),
      shape: _shape(AppRadius.md),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      linearTrackColor: colors.surfaceContainerHigh,
      circularTrackColor: colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      constraints: BoxConstraints.tight(const Size.square(28)),
    ),
  );
}

final ThemeData _lightTheme = _buildTheme(_colors, _background);
final ThemeData _darkTheme = _buildTheme(_darkColors, _darkBackground);

ThemeData get appTheme => _lightTheme;
ThemeData get appDarkTheme => _darkTheme;
