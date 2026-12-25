import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// One set of the log, read only: the docked editor changes its values.
/// Tapping the row selects it for the dock.
class LoggerSetRow extends StatelessWidget {
  final int idx;
  final int reps;
  final double kgs;

  /// A logged set shows a check in place of its number.
  final bool logged;

  /// The set the dock opens on when nothing is selected.
  final bool next;

  /// The set the dock edits now.
  final bool selected;
  final VoidCallback? onTap;

  const LoggerSetRow({
    super.key,
    required this.idx,
    required this.reps,
    required this.kgs,
    this.logged = false,
    this.next = false,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // Only Next is filled; logged and upcoming chips are quiet.
    Widget chip(Widget child, {required Color color}) => Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: child,
    );
    final numberStyle = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w600,
    );
    final Widget number;
    if (logged) {
      number = chip(
        Icon(Icons.check, size: 18, color: colors.primary),
        color: colors.surfaceContainerLow,
      );
    } else if (next) {
      number = chip(
        Text(
          '${idx + 1}',
          style: numberStyle?.copyWith(color: colors.onPrimary),
        ),
        color: colors.primary,
      );
    } else {
      number = chip(
        Text(
          '${idx + 1}',
          style: numberStyle?.copyWith(color: colors.onSurfaceVariant),
        ),
        color: colors.surfaceContainerLow,
      );
    }
    final locale = Localizations.localeOf(context).toString();
    final weight = NumberFormat.decimalPattern(locale).format(kgs);
    final numerals = theme.textTheme.titleMedium?.copyWith(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: colors.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final units = theme.textTheme.labelMedium?.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: colors.onSurfaceVariant,
    );
    Widget value(String numeral, String unit) => Text.rich(
      TextSpan(
        children: [
          TextSpan(text: numeral, style: numerals),
          TextSpan(text: ' $unit', style: units),
        ],
      ),
      maxLines: 1,
    );
    final radius = BorderRadius.circular(AppRadius.md);
    return Semantics(
      selected: selected,
      // The row says what the chip shows, and what the numerals mean.
      label: [
        if (logged) l10n.setLoggedLabel(idx + 1),
        l10n.goalSubtitle(kgs, reps),
      ].join(', '),
      excludeSemantics: true,
      onTap: onTap == null ? null : () => onTap!(),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap?.call();
          },
          child: Ink(
            decoration: BoxDecoration(
              color: next ? colors.primaryContainer : null,
              borderRadius: radius,
              // The outline, not the tint alone, says which set is selected.
              border: selected
                  ? Border.all(color: colors.primary, width: 2)
                  : null,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  spacing: AppSpacing.sm,
                  children: [
                    SizedBox(width: 34, child: Center(child: number)),
                    // A fixed, right-aligned weight cell: the × and the reps
                    // sit at one x in every row.
                    SizedBox(
                      width: 64,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: value(weight, l10n.kgUnit),
                      ),
                    ),
                    Text('×', style: units),
                    value('$reps', l10n.repsUnit),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
