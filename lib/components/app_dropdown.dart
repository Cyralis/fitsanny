import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Picks one value from a short, fixed list in a menu below the field.
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hintText,
    this.borderless = false,
  });

  final T? value;
  final Map<T, String> items;
  final ValueChanged<T?> onChanged;
  final String? hintText;

  /// For settings rows: no border, and only as wide as the longest option.
  final bool borderless;

  static const double _optionHeight = 48;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DropdownMenu<T>(
      selectOnly: true,
      enableSearch: false,
      initialSelection: value,
      hintText: hintText,
      expandedInsets: borderless ? null : EdgeInsets.zero,
      alignmentOffset: const Offset(0, AppSpacing.xs),
      menuHeight: _optionHeight * 5 + AppSpacing.sm,
      textAlign: borderless ? TextAlign.end : TextAlign.start,
      textStyle: borderless
          ? theme.textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant)
          : null,
      inputDecorationTheme: borderless
          ? const InputDecorationTheme(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              constraints: BoxConstraints.tightFor(height: _optionHeight),
            )
          : null,
      selectedTrailingIcon: Icon(Icons.arrow_drop_up, color: colors.primary),
      onSelected: (selected) {
        HapticFeedback.selectionClick();
        onChanged(selected);
      },
      dropdownMenuEntries: [
        for (final MapEntry(:key, value: label) in items.entries)
          DropdownMenuEntry(
            value: key,
            label: label,
            trailingIcon: key == value ? const Icon(Icons.check) : null,
            style: MenuItemButton.styleFrom(
              minimumSize: const Size.fromHeight(_optionHeight),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              textStyle: theme.textTheme.bodyLarge,
              backgroundColor: key == value ? colors.primaryContainer : null,
              foregroundColor: key == value
                  ? colors.onPrimaryContainer
                  : colors.onSurface,
              iconColor: colors.onPrimaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
          ),
      ],
    );
  }
}
