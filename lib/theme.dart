import 'package:flutter/material.dart';

/// Spacing, radius and shadow tokens shared by every screen.
/// Colors stay in [ColorScheme] so a dark scheme can be added later.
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
}

/// Tint Material uses for its own elevation shadow on floating parts. Material
/// cannot take [AppShadows.soft] directly, so this approximates it.
const Color _elevationShadow = Color(0x5218181B);

const Color _background = Color(0xFFF7F7F8);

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

final InputDecorationTheme _fields = InputDecorationTheme(
  filled: true,
  fillColor: _colors.surface,
  contentPadding: const EdgeInsets.all(12),
  hintStyle: _text.bodyLarge!.copyWith(color: _colors.onSurfaceVariant),
  errorStyle: _text.bodySmall!.copyWith(color: _colors.error),
  suffixIconColor: _colors.onSurfaceVariant,
  border: _fieldBorder(_colors.outline),
  enabledBorder: _fieldBorder(_colors.outline),
  focusedBorder: _fieldBorder(_colors.primary, 2),
  errorBorder: _fieldBorder(_colors.error, 2),
  focusedErrorBorder: _fieldBorder(_colors.error, 2),
);

const Size _buttonSize = Size(64, 48);

ThemeData _themeData = ThemeData(
  colorScheme: _colors,
  useMaterial3: true,
  textTheme: _text,
  scaffoldBackgroundColor: _background,
  dividerColor: _colors.outlineVariant,
  dividerTheme: DividerThemeData(
    color: _colors.outlineVariant,
    space: 1,
    thickness: 1,
  ),
  appBarTheme: AppBarTheme(
    toolbarHeight: 56,
    backgroundColor: _background,
    foregroundColor: _colors.onSurface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
    titleTextStyle: _text.titleLarge!.copyWith(color: _colors.onSurface),
    iconTheme: IconThemeData(size: 22, color: _colors.onSurfaceVariant),
    actionsIconTheme: IconThemeData(size: 22, color: _colors.onSurfaceVariant),
  ),
  cardTheme: CardThemeData(
    color: _colors.surface,
    elevation: 0,
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    shape: _shape(AppRadius.lg, _colors.outlineVariant),
  ),
  listTileTheme: ListTileThemeData(
    minTileHeight: 64,
    titleTextStyle: _text.titleMedium!.copyWith(color: _colors.onSurface),
    subtitleTextStyle: _text.bodyMedium!.copyWith(
      color: _colors.onSurfaceVariant,
    ),
    iconColor: _colors.onSurfaceVariant,
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: _colors.surface,
    titleTextStyle: _text.headlineSmall!.copyWith(color: _colors.onSurface),
    contentTextStyle: _text.bodyMedium!.copyWith(color: _colors.onSurface),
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
    backgroundColor: _colors.surface,
    shape: _shape(AppRadius.lg),
  ),
  navigationBarTheme: NavigationBarThemeData(
    height: 68,
    elevation: 0,
    backgroundColor: _colors.surface,
    surfaceTintColor: Colors.transparent,
    shadowColor: Colors.transparent,
    indicatorColor: _colors.primaryContainer,
    indicatorShape: const StadiumBorder(),
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        size: 22,
        color: states.contains(WidgetState.selected)
            ? _colors.onPrimaryContainer
            : _colors.onSurfaceVariant,
      ),
    ),
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => _text.labelSmall!.copyWith(
        letterSpacing: 0,
        color: states.contains(WidgetState.selected)
            ? _colors.primary
            : _colors.onSurfaceVariant,
      ),
    ),
  ),
  inputDecorationTheme: _fields,
  searchBarTheme: SearchBarThemeData(
    elevation: const WidgetStatePropertyAll(0),
    backgroundColor: WidgetStatePropertyAll(_colors.surface),
    side: WidgetStatePropertyAll(BorderSide(color: _colors.outline)),
    shape: WidgetStatePropertyAll(_shape(AppRadius.md)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
    constraints: const BoxConstraints(minHeight: 48),
    textStyle: WidgetStatePropertyAll(_text.bodyLarge),
    hintStyle: WidgetStatePropertyAll(
      _text.bodyLarge!.copyWith(color: _colors.onSurfaceVariant),
    ),
  ),
  searchViewTheme: SearchViewThemeData(
    backgroundColor: _colors.surface,
    dividerColor: _colors.outlineVariant,
  ),
  dropdownMenuTheme: DropdownMenuThemeData(
    textStyle: _text.titleMedium!.copyWith(color: _colors.onSurface),
    inputDecorationTheme: _fields.copyWith(
      constraints: const BoxConstraints.tightFor(height: 48),
    ),
    menuStyle: MenuStyle(
      backgroundColor: WidgetStatePropertyAll(_colors.surface),
      elevation: const WidgetStatePropertyAll(8),
      padding: const WidgetStatePropertyAll(EdgeInsets.all(AppSpacing.xs)),
      shape: WidgetStatePropertyAll(
        _shape(AppRadius.md, _colors.outlineVariant),
      ),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: _buttonSize,
      iconSize: 18,
      elevation: 0,
      textStyle: _text.labelLarge,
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
          backgroundColor: _colors.surface,
          foregroundColor: _colors.onSurface,
          textStyle: _text.labelLarge,
          side: BorderSide(color: _colors.outline),
          shape: _shape(AppRadius.md),
        ).copyWith(
          overlayColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.pressed)
                ? _colors.surfaceContainerLow
                : null,
          ),
        ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      minimumSize: _buttonSize,
      iconSize: 18,
      textStyle: _text.labelLarge,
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
    backgroundColor: _colors.primary,
    foregroundColor: _colors.onPrimary,
    elevation: 6,
    highlightElevation: 6,
    sizeConstraints: BoxConstraints.tight(const Size.square(56)),
    shape: _shape(AppRadius.lg),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: _colors.inverseSurface,
    elevation: 6,
    insetPadding: const EdgeInsets.all(AppSpacing.md),
    contentTextStyle: _text.bodyMedium!.copyWith(
      color: _colors.onInverseSurface,
    ),
    shape: _shape(AppRadius.md),
  ),
  progressIndicatorTheme: ProgressIndicatorThemeData(
    linearTrackColor: _colors.surfaceContainerHigh,
    circularTrackColor: _colors.surfaceContainerHigh,
    borderRadius: BorderRadius.circular(AppRadius.sm),
    constraints: BoxConstraints.tight(const Size.square(28)),
  ),
);

ThemeData get appTheme => _themeData;
