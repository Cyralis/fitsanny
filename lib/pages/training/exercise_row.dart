import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/components/exercise_dropdown.dart';
import 'package:fitsanny/components/form_stepper.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ExerciseRow extends StatelessWidget {
  final int exerciseIndex;
  final int fieldId;
  final VoidCallback onDelete;

  const ExerciseRow({
    super.key,
    required this.exerciseIndex,
    required this.fieldId,
    required this.onDelete,
  });

  Future<void> _confirmDelete(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteExerciseTitle),
        content: Text(l10n.deleteExerciseMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) onDelete();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<TrainingCubit, TrainingState>(
      builder: (context, state) {
        if (state is! NewTraining) return const SizedBox.shrink();
        final exercise = state.newTraining.exercises[exerciseIndex];
        return Card(
          margin: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Column(
              spacing: AppSpacing.md,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ReorderableDragStartListener(
                      index: exerciseIndex,
                      child: Tooltip(
                        message: l10n.reorderExerciseTooltip,
                        child: const SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(Icons.drag_handle),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        l10n.exerciseNumber(exerciseIndex + 1),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.delete,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _confirmDelete(context),
                    ),
                  ],
                ),
                ExerciseDropdown(
                  name: 'exercise_$fieldId',
                  exerciseIndex: exerciseIndex,
                ),
                Row(
                  spacing: AppSpacing.md,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: FormStepper(
                        name: 'sets_$fieldId',
                        label: l10n.setsLabel,
                        initialValue: exercise.plannedSets,
                        isInteger: true,
                        minValue: 1,
                        showStepperButtons: false,
                      ),
                    ),
                    Expanded(
                      child: FormStepper(
                        name: 'reps_$fieldId',
                        label: l10n.repsLabel,
                        initialValue: exercise.reps,
                        isInteger: true,
                        showStepperButtons: false,
                      ),
                    ),
                  ],
                ),
                FormStepper(
                  name: 'kgs_$fieldId',
                  label: l10n.kgsLabel,
                  initialValue: exercise.kgs,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
