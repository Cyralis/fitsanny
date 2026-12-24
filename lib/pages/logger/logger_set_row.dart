import 'package:fitsanny/components/form_stepper.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:fitsanny/l10n/app_localizations.dart';

class LoggerSetRow extends StatelessWidget {
  final int idx;
  final int exerciseId;
  final int reps;
  final double kgs;

  const LoggerSetRow({
    super.key,
    required this.idx,
    required this.exerciseId,
    required this.reps,
    required this.kgs,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final set = l10n.setLabel(idx + 1);
    return _SetColumns(
      number: Text('${idx + 1}'),
      weight: FormStepper(
        name: 'kgs_${exerciseId}_$idx',
        label: '${l10n.kgsLabel}, $set',
        initialValue: kgs,
        showLabel: false,
      ),
      reps: FormStepper(
        name: 'reps_${exerciseId}_$idx',
        label: '${l10n.repsLabel}, $set',
        initialValue: reps,
        isInteger: true,
        showStepperButtons: false,
        showLabel: false,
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
    return DefaultTextStyle.merge(
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      child: _SetColumns(
        number: Text(l10n.setColumn),
        weight: Text(l10n.kgsLabel, textAlign: TextAlign.center),
        reps: Text(l10n.repsLabel, textAlign: TextAlign.center),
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
        Expanded(flex: 3, child: weight),
        Expanded(flex: 2, child: reps),
      ],
    );
  }
}
