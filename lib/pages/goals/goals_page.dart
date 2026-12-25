import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_state.dart';
import 'package:fitsanny/components/empty_state.dart';
import 'package:fitsanny/components/list_card.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  @override
  void initState() {
    super.initState();
    context.read<GoalCubit>().loadGoals();
    context.read<ExerciseNameCubit>().loadExerciseNames();
  }

  void _confirmDeleteGoal(BuildContext context, Goal goal) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext)!;
        return AlertDialog(
          title: Text(l10n.confirmDeleteGoalTitle),
          content: Text(l10n.confirmDeleteGoalMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () {
                HapticFeedback.mediumImpact();
                dialogContext.read<GoalCubit>().deleteGoal(goal.id!);
                Navigator.pop(dialogContext);
              },
              child: Text(l10n.delete),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.myGoalsTitle,
                style: theme.textTheme.headlineSmall,
              ),
            ),
            IconButton.filledTonal(
              tooltip: l10n.addGoalTitle,
              onPressed: () {
                HapticFeedback.selectionClick();
                context.push('/goals/new');
              },
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: BlocBuilder<GoalCubit, GoalState>(
            builder: (context, state) {
              if (state is GoalsLoading) {
                return const Center(child: CircularProgressIndicator());
              } else if (state is GoalsLoaded) {
                if (state.goals.isEmpty) {
                  return EmptyState(
                    icon: Icons.flag_outlined,
                    title: l10n.noGoalsSetYet,
                    message: l10n.noGoalsHint,
                  );
                }
                return SingleChildScrollView(
                  child: BlocBuilder<ExerciseNameCubit, ExerciseNamesState>(
                    builder: (context, exerciseNameState) {
                      final names = {
                        if (exerciseNameState is ExerciseNamesLoaded)
                          for (final exercise
                              in exerciseNameState.exerciseNames)
                            exercise.id: exercise.name,
                      };
                      return ListCard(
                        children: [
                          for (final goal in state.goals)
                            ListTile(
                              contentPadding: const EdgeInsets.only(
                                left: AppSpacing.md,
                                right: AppSpacing.xs,
                              ),
                              title: Text(
                                names[goal.exerciseId] ?? l10n.unknownExercise,
                              ),
                              subtitle: Text(
                                goal.isFreeWeight
                                    ? l10n.goalSubtitleFreeWeight(goal.reps)
                                    : l10n.goalSubtitle(goal.kgs, goal.reps),
                              ),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                context.push('/goals/${goal.id}');
                              },
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: l10n.edit,
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => context.push(
                                      '/goals/${goal.id}/edit',
                                      extra: goal,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: l10n.delete,
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () =>
                                        _confirmDeleteGoal(context, goal),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                );
              } else if (state is GoalError) {
                return Center(child: Text(l10n.errorPrefix(state.message)));
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ],
    );
  }
}
