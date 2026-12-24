import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:fitsanny/pages/home/charts/chart_data.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/theme.dart';

class GoalProgressChart extends StatelessWidget {
  final ChartData data;

  const GoalProgressChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final isReps = data.goal.type == GoalType.reps;
    final current = isReps
        ? (data.latestSet?.reps.toDouble() ?? 0.0)
        : (data.latestSet?.kgs ?? 0.0);
    final target = isReps ? data.goal.reps.toDouble() : data.goal.kgs;
    final progress = target > 0
        ? (current / target).clamp(0.0, 1.0).toDouble()
        : 1.0;
    // Rounded down, so 100% always means the goal is reached.
    final percent = target > 0
        ? (current * 100 / target).floor().clamp(0, 100)
        : 100;

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(child: Text(data.exerciseName, style: titleStyle)),
                Text('$percent%', style: theme.textTheme.labelLarge),
              ],
            ),
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            DefaultTextStyle.merge(
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              child: Row(
                spacing: AppSpacing.sm,
                children: [
                  Expanded(
                    child: Text(
                      isReps
                          ? l10n.goalProgressReps(
                              current.toInt(),
                              target.toInt(),
                            )
                          : l10n.goalProgress(current, target),
                    ),
                  ),
                  if (!isReps && data.latestSet != null)
                    Text(l10n.reps(data.latestSet!.reps)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
