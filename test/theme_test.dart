import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('design tokens resolve from the theme', (tester) async {
    late ThemeData theme;
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: Builder(
          builder: (context) {
            theme = Theme.of(context);
            return const Scaffold();
          },
        ),
      ),
    );

    final colors = theme.colorScheme;
    expect(colors.primary, const Color(0xFF553C9A));
    expect(colors.onPrimary, const Color(0xFFFFFFFF));
    expect(colors.primaryContainer, const Color(0xFFECE8F7));
    expect(colors.outline, const Color(0xFF85858F));
    expect(colors.outlineVariant, const Color(0xFFE2E2E6));
    expect(colors.error, const Color(0xFFB42318));
    expect(theme.scaffoldBackgroundColor, const Color(0xFFF7F7F8));
    expect(theme.cardTheme.color, const Color(0xFFFFFFFF));
    expect(colors.surface, const Color(0xFFFFFFFF));
    expect(colors.surfaceContainerHigh, const Color(0xFFE9E9EC));
  });

  testWidgets('dark scheme applies when the platform brightness is dark', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    late ThemeData theme;
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        darkTheme: appDarkTheme,
        themeMode: ThemeMode.system,
        home: Builder(
          builder: (context) {
            theme = Theme.of(context);
            return const Scaffold();
          },
        ),
      ),
    );

    final colors = theme.colorScheme;
    expect(theme.brightness, Brightness.dark);
    expect(colors.primary, const Color(0xFFBDA8F2));
    expect(colors.onPrimary, const Color(0xFF25174D));
    expect(colors.primaryContainer, const Color(0xFF3B2875));
    expect(colors.surface, const Color(0xFF18181B));
    expect(colors.onSurface, const Color(0xFFF4F4F5));
    expect(colors.outlineVariant, const Color(0xFF34343A));
    expect(theme.scaffoldBackgroundColor, const Color(0xFF0F0F11));
    expect(theme.cardTheme.color, const Color(0xFF18181B));
    expect(theme.textTheme.bodyMedium!.color, const Color(0xFFF4F4F5));
    expect(AppShadows.of(Brightness.dark), AppShadows.softDark);
    expect(AppShadows.of(Brightness.light), AppShadows.soft);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.primary, const Color(0xFF553C9A));
  });

  testWidgets('type, radius and shadow tokens resolve', (tester) async {
    final text = appTheme.textTheme;
    expect(text.headlineMedium!.fontFamily, 'Roboto');
    expect(text.headlineMedium!.fontSize, 24);
    expect(text.headlineMedium!.letterSpacing, -0.3);
    expect(text.headlineSmall!.fontSize, 18);
    expect(text.headlineSmall!.fontWeight, FontWeight.w600);
    expect(text.titleMedium!.fontWeight, FontWeight.w500);
    expect(text.bodyMedium!.fontSize, 14);
    expect(text.bodyMedium!.letterSpacing, 0);
    expect(text.labelLarge!.fontSize, 14);
    expect(text.labelSmall!.fontSize, 11);

    expect(AppRadius.sm, 6);
    expect(AppRadius.md, 10);
    expect(AppRadius.lg, 14);

    final shadow = AppShadows.soft.single;
    expect(shadow.color, const Color(0x1F18181B));
    expect(shadow.offset, const Offset(0, 8));
    expect(shadow.blurRadius, 24);
  });
}
