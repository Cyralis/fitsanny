import 'package:fitsanny/components/form_stepper.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fitsanny/l10n/app_localizations.dart';

class LoggerSetRow extends StatelessWidget {
  final int idx;
  final int exerciseId;
  final int reps;
  final double kgs;

  /// A logged set shows a check in place of its number; tapping it un-logs.
  final bool logged;

  /// The set the Log set button confirms next.
  final bool current;
  final VoidCallback? onUnlog;

  /// The user changed the weight or reps of this set (typed or +/-).
  final ValueChanged<num?>? onKgsChanged;
  final ValueChanged<num?>? onRepsChanged;

  const LoggerSetRow({
    super.key,
    required this.idx,
    required this.exerciseId,
    required this.reps,
    required this.kgs,
    this.logged = false,
    this.current = false,
    this.onUnlog,
    this.onKgsChanged,
    this.onRepsChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final set = l10n.setLabel(idx + 1);
    final Widget number;
    if (logged) {
      number = Tooltip(
        message: l10n.markSetNotLogged,
        child: Semantics(
          button: true,
          label: l10n.setLoggedLabel(idx + 1),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            onTap: () {
              HapticFeedback.selectionClick();
              onUnlog?.call();
            },
            child: Center(
              child: Icon(Icons.check, size: 20, color: colors.primary),
            ),
          ),
        ),
      );
    } else if (current) {
      number = Center(
        child: Container(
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
        ),
      );
    } else {
      number = Center(child: Text('${idx + 1}'));
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: logged || current ? colors.primaryContainer : null,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: _row(number, set, l10n),
      ),
    );
  }

  Widget _row(Widget number, String set, AppLocalizations l10n) {
    return _SetColumns(
      number: number,
      weight: FormStepper(
        name: 'kgs_${exerciseId}_$idx',
        label: '${l10n.kgsLabel}, $set',
        initialValue: kgs,
        showLabel: false,
        onUserChanged: onKgsChanged,
      ),
      reps: FormStepper(
        name: 'reps_${exerciseId}_$idx',
        label: '${l10n.repsLabel}, $set',
        initialValue: reps,
        isInteger: true,
        showLabel: false,
        onUserChanged: onRepsChanged,
      ),
    );
  }
}

/// Column names above the [LoggerSetRow]s of one exercise.
class LoggerSetHeader extends StatelessWidget {
  const LoggerSetHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: DefaultTextStyle.merge(
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
        child: _SetColumns(
          number: Text(l10n.setColumn),
          weight: Text(l10n.kgsLabel, textAlign: TextAlign.center),
          reps: Text(l10n.repsLabel, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

class _SetColumns extends StatelessWidget {
  const _SetColumns({
    required this.number,
    required this.weight,
    required this.reps,
  });

  final Widget number;
  final Widget weight;
  final Widget reps;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpacing.sm,
      children: [
        SizedBox(width: 34, child: number),
        Expanded(child: weight),
        Expanded(child: reps),
      ],
    );
  }
}
