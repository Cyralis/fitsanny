import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    final Widget number;
    if (logged) {
      number = Icon(
        Icons.check,
        size: 20,
        color: colors.primary,
        semanticLabel: l10n.setLoggedLabel(idx + 1),
      );
    } else if (next) {
      number = Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.primary,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Text(
          '${idx + 1}',
          style: theme.textTheme.labelLarge?.copyWith(
            color: colors.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    } else {
      number = Text('${idx + 1}');
    }
    final radius = BorderRadius.circular(AppRadius.md);
    return Semantics(
      selected: selected,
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
                    Expanded(
                      child: Text(
                        l10n.goalSubtitle(kgs, reps),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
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
