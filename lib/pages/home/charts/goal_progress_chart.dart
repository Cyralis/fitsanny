import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/pages/home/charts/chart_data.dart';
import 'package:fitsanny/theme.dart';
import 'package:fitsanny/utils/format_delta.dart';
import 'package:flutter/material.dart';

/// A goal as a row of the list card on Home: name, percentage, bar, the
/// figures and the change over the last 30 days.
class GoalProgressChart extends StatelessWidget {
  final ChartData data;
  final VoidCallback? onTap;

  const GoalProgressChart({super.key, required this.data, this.onTap});

  @override
  Widget build(BuildContext context) {
    // A free weight goal has no load to reach: its target is the reps.
    final isReps = data.goal.type == GoalType.reps || data.goal.isFreeWeight;
    double measure(double kgs, int reps) => isReps ? reps.toDouble() : kgs;
    final current = data.latestSet == null
        ? 0.0
        : measure(data.latestSet!.kgs, data.latestSet!.reps);
    final target = measure(data.goal.kgs, data.goal.reps);
    final progress = target > 0
        ? (current / target).clamp(0.0, 1.0).toDouble()
        : 1.0;
    // Rounded down, so 100% always means the goal is reached.
    final percent = target > 0
        ? (current * 100 / target).floor().clamp(0, 100)
        : 100;

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();

    String? deltaText;
    var deltaIsUp = false;
    if (data.latestSet != null && data.previousSet != null) {
      final delta =
          current - measure(data.previousSet!.kgs, data.previousSet!.reps);
      if (isNoChange(delta)) {
        deltaText = l10n.homeGoalDeltaSame;
      } else {
        final text = formatDelta(delta, locale);
        deltaText = isReps
            ? l10n.homeGoalDeltaReps(text)
            : l10n.homeGoalDeltaKg(text);
        deltaIsUp = delta > 0;
      }
    }

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: AppSpacing.sm,
                children: [
                  Expanded(
                    child: Text(
                      data.exerciseName,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text('$percent%', style: theme.textTheme.titleMedium),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                semanticsLabel: data.exerciseName,
                semanticsValue: '$percent%',
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (deltaText != null)
                    Flexible(
                      child: Text(
                        deltaText,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: deltaIsUp
                              ? FontWeight.w500
                              : FontWeight.w400,
                          color: deltaIsUp
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
