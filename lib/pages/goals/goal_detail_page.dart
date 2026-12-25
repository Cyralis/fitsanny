import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_detail_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_detail_state.dart';
import 'package:fitsanny/bloc/goal/goal_state.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/model/performance.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// One goal: how far along it is, what was logged last and how that compares
/// with the time before. Opened from the goals list.
class GoalDetailPage extends StatefulWidget {
  final int goalId;

  const GoalDetailPage({super.key, required this.goalId});

  @override
  State<GoalDetailPage> createState() => _GoalDetailPageState();
}

class _GoalDetailPageState extends State<GoalDetailPage> {
  @override
  void initState() {
    super.initState();
    context.read<ExerciseNameCubit>().loadExerciseNames();
  }

  Goal? _find(GoalState state) {
    if (state is! GoalsLoaded) return null;
    for (final goal in state.goals) {
      if (goal.id == widget.goalId) return goal;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<GoalCubit, GoalState>(
      builder: (context, state) {
        final goal = _find(state);
        if (goal == null) {
          return Scaffold(
            appBar: AppBar(),
            body: state is GoalError
                ? Center(child: Text(l10n.errorPrefix(state.message)))
                : const Center(child: CircularProgressIndicator()),
          );
        }
        return _GoalDetailScaffold(goal: goal);
      },
    );
  }
}

class _GoalDetailScaffold extends StatefulWidget {
  final Goal goal;

  const _GoalDetailScaffold({required this.goal});

  @override
  State<_GoalDetailScaffold> createState() => _GoalDetailScaffoldState();
}

class _GoalDetailScaffoldState extends State<_GoalDetailScaffold> {
  @override
  void initState() {
    super.initState();
    context.read<GoalDetailCubit>().load(widget.goal.exerciseId);
  }

  @override
  void didUpdateWidget(_GoalDetailScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.goal.exerciseId != widget.goal.exerciseId) {
      context.read<GoalDetailCubit>().load(widget.goal.exerciseId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final goal = widget.goal;
    final names = context.watch<ExerciseNameCubit>().state;
    final name = names is ExerciseNamesLoaded
        ? names.exerciseNames
              .where((e) => e.id == goal.exerciseId)
              .map((e) => e.name)
              .firstOrNull
        : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(name ?? l10n.unknownExercise),
        actions: [
          IconButton(
            tooltip: l10n.editGoalTitle,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              HapticFeedback.selectionClick();
              context.push('/goals/${goal.id}/edit', extra: goal);
            },
          ),
        ],
      ),
      body: BlocBuilder<GoalDetailCubit, GoalDetailState>(
        builder: (context, state) {
          if (state is GoalDetailLoaded) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              children: [_ProgressCard(goal: goal, state: state)],
            );
          }
          if (state is GoalDetailError) {
            return Center(child: Text(l10n.errorPrefix(state.message)));
          }
          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final Goal goal;
  final GoalDetailLoaded state;

  const _ProgressCard({required this.goal, required this.state});

  /// A free-weight goal has no load to compare, so it counts reps.
  bool get _byReps => goal.type == GoalType.reps || goal.isFreeWeight;

  num _valueOf(LoggedSet logged) => _byReps ? logged.set.reps : logged.set.kgs;

  String _summary(AppLocalizations l10n, int reps, double kgs) =>
      goal.isFreeWeight
      ? l10n.goalSubtitleFreeWeight(reps)
      : l10n.goalSubtitle(kgs, reps);

  /// "+2.5 kg vs last time", written out so the sign is never the only cue.
  /// Null when there is nothing to compare with.
  ({String text, bool improved})? _delta(AppLocalizations l10n) {
    final latest = state.latest;
    final previous = state.previous;
    if (latest == null || previous == null) return null;
    // Whole tenths only: the steppers move in tenths, floats add noise.
    final change = ((_valueOf(latest) - _valueOf(previous)) * 10).round() / 10;
    if (change == 0) {
      return (
        text: _byReps ? l10n.goalDeltaRepsSame : l10n.goalDeltaWeightSame,
        improved: false,
      );
    }
    final up = change > 0;
    final amount = change.abs();
    final text = _byReps
        ? (up
              ? l10n.goalDeltaRepsUp(amount.round())
              : l10n.goalDeltaRepsDown(amount.round()))
        : (up
              ? l10n.goalDeltaWeightUp(amount)
              : l10n.goalDeltaWeightDown(amount));
    return (text: text, improved: up);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final latest = state.latest;
    final target = _byReps ? goal.reps.toDouble() : goal.kgs;
    final current = latest == null ? 0.0 : _valueOf(latest).toDouble();
    final progress = target > 0
        ? (current / target).clamp(0.0, 1.0).toDouble()
        : 0.0;
    // Rounded down, so 100% always means the goal is reached.
    final percent = target > 0
        ? (current * 100 / target).floor().clamp(0, 100)
        : 0;
    final valueText = latest == null
        ? l10n.goalNotLoggedYet
        : _byReps
        ? l10n.goalProgressReps(current.toInt(), target.toInt())
        : l10n.goalProgress(current, target);

    final locale = Localizations.localeOf(context).toString();
    final date = latest?.date;
    final lastLogged = latest == null
        ? null
        : date == null
        ? l10n.goalLastLoggedNoDate(
            _summary(l10n, latest.set.reps, latest.set.kgs),
          )
        : l10n.goalLastLogged(
            _summary(l10n, latest.set.reps, latest.set.kgs),
            DateFormat.yMMMd(locale).format(date),
          );
    final delta = _delta(l10n);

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
                Expanded(
                  child: Text(
                    valueText,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text('$percent%', style: theme.textTheme.titleMedium),
              ],
            ),
            // The bar says nothing by itself: read the value and percentage.
            Semantics(
              label: l10n.goalProgressLabel,
              value: '$valueText, $percent%',
              child: ExcludeSemantics(
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
            ),
            Text(
              l10n.goalTargetLine(_summary(l10n, goal.reps, goal.kgs)),
              style: muted,
            ),
            if (lastLogged != null) Text(lastLogged, style: muted),
            if (latest == null) Text(l10n.goalNotLoggedHint, style: muted),
            if (delta != null)
              Text(
                delta.text,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: delta.improved ? FontWeight.w500 : null,
                  color: delta.improved
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
