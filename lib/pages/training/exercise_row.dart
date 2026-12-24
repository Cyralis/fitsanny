import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/components/exercise_dropdown.dart';
import 'package:fitsanny/components/form_stepper.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ExerciseRow extends StatelessWidget {
  final int exerciseIndex;
  final int fieldId;

  const ExerciseRow({
    super.key,
    required this.exerciseIndex,
    required this.fieldId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrainingCubit, TrainingState>(
      builder: (context, state) {
        if (state is! NewTraining) {
          return Center(
            child: Text('Wrong current state ${state.runtimeType}'),
          );
        }
        final exercise = state.newTraining.exercises[exerciseIndex];
        return Container(
          decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              spacing: 10.0,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.max,
              children: [
                ExerciseDropdown(
                  name: 'exercise_$fieldId',
                  exerciseIndex: exerciseIndex,
                ),
                Row(
                  spacing: 10.0,
                  children: [
                    Expanded(
                      child: FormStepper(
                        name: 'sets_$fieldId',
                        label: AppLocalizations.of(context)!.setsLabel,
                        step: 1,
                        initialValue: exercise.plannedSets,
                        isInteger: true,
                        minValue: 1,
                        showStepperButtons: false,
                      ),
                    ),
                    Expanded(
                      child: FormStepper(
                        name: 'reps_$fieldId',
                        label: AppLocalizations.of(context)!.repsLabel,
                        step: 1,
                        initialValue: exercise.reps,
                        isInteger: true,
                        showStepperButtons: false,
                      ),
                    ),
                  ],
                ),
                FormStepper(
                  name: 'kgs_$fieldId',
                  label: AppLocalizations.of(context)!.kgsLabel,
                  step: 0.5,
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
