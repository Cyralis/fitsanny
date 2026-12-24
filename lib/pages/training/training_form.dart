import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/components/labeled_field.dart';
import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/theme.dart';
import 'package:fitsanny/pages/training/exercise_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:go_router/go_router.dart';
import 'package:fitsanny/l10n/app_localizations.dart';

class TrainingForm extends StatefulWidget {
  const TrainingForm({super.key});

  @override
  State<TrainingForm> createState() => _TrainingFormState();
}

class _TrainingFormState extends State<TrainingForm> {
  final GlobalKey<FormBuilderState> _formKey = GlobalKey<FormBuilderState>();
  final List<int> _exerciseFieldIds = [];
  int _nextExerciseFieldId = 0;

  void _syncExerciseFieldIds(int count) {
    while (_exerciseFieldIds.length < count) {
      _exerciseFieldIds.add(_nextExerciseFieldId++);
    }
    if (_exerciseFieldIds.length > count) {
      _exerciseFieldIds.removeRange(count, _exerciseFieldIds.length);
    }
  }

  @override
  void initState() {
    super.initState();
    context.read<ExerciseNameCubit>().loadExerciseNames();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        context.read<TrainingCubit>().loadTrainings();
      },
      child: Scaffold(
        appBar: AppBar(
          title: BlocBuilder<TrainingCubit, TrainingState>(
            builder: (context, state) => Text(
              state is NewTraining && state.newTraining.id != null
                  ? l10n.updateTrainingTitle
                  : l10n.addTraining,
            ),
          ),
        ),
        body: BlocConsumer<TrainingCubit, TrainingState>(
          listener: (context, state) {
            if (state is TrainingsLoaded) {
              // Opening the Log tab also loads trainings; don't come back then.
              if (ModalRoute.of(context)!.isCurrent) context.go('/training');
            } else if (state is TrainingsError) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(state.message)));
            }
          },
          builder: (context, state) {
            if (state is! NewTraining) {
              return const Center(child: CircularProgressIndicator());
            }
            _syncExerciseFieldIds(state.newTraining.exercises.length);

            return Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: FormBuilder(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ReorderableListView.builder(
                        buildDefaultDragHandles: false,
                        // Saving reads every exercise from its field, so keep
                        // them all built.
                        // shortcut: 100000px (~300 exercises), use a plain
                        // Column if trainings ever get longer.
                        scrollCacheExtent: const ScrollCacheExtent.pixels(
                          100000,
                        ),
                        header: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpacing.md,
                            children: [
                              LabeledField(
                                label: l10n.titleLabel,
                                child: FormBuilderTextField(
                                  name: 'title',
                                  initialValue: state.newTraining.title,
                                  onChanged: (value) {
                                    context
                                        .read<TrainingCubit>()
                                        .startNewTraining(
                                          state.newTraining.copyWith(
                                            title: value,
                                          ),
                                        );
                                  },
                                  validator: FormBuilderValidators.required(
                                    errorText: l10n.titleRequired,
                                  ),
                                ),
                              ),
                              LabeledField(
                                label: l10n.descriptionLabel,
                                child: FormBuilderTextField(
                                  name: 'description',
                                  initialValue: state.newTraining.description,
                                  onChanged: (value) {
                                    context
                                        .read<TrainingCubit>()
                                        .startNewTraining(
                                          state.newTraining.copyWith(
                                            description: value,
                                          ),
                                        );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        footer: OutlinedButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            _exerciseFieldIds.add(_nextExerciseFieldId++);
                            context
                                .read<TrainingCubit>()
                                .addExerciseToNewTraining(
                                  Exercise(
                                    exerciseNameId: 0,
                                    reps: 0,
                                    kgs: 0.0,
                                  ),
                                );
                          },
                          child: Text(l10n.addExercise),
                        ),
                        itemCount: state.newTraining.exercises.length,
                        onReorderItem: (oldIndex, newIndex) {
                          if (newIndex == oldIndex) return;

                          final updatedExercises = List<Exercise>.from(
                            state.newTraining.exercises,
                          );
                          final movedExercise = updatedExercises.removeAt(
                            oldIndex,
                          );
                          updatedExercises.insert(newIndex, movedExercise);

                          final updatedFieldIds = List<int>.from(
                            _exerciseFieldIds,
                          );
                          final movedFieldId = updatedFieldIds.removeAt(
                            oldIndex,
                          );
                          updatedFieldIds.insert(newIndex, movedFieldId);
                          setState(() {
                            _exerciseFieldIds
                              ..clear()
                              ..addAll(updatedFieldIds);
                          });
                          context.read<TrainingCubit>().startNewTraining(
                            state.newTraining.copyWith(
                              exercises: updatedExercises,
                            ),
                          );
                        },
                        itemBuilder: (context, index) {
                          return ExerciseRow(
                            key: ValueKey(_exerciseFieldIds[index]),
                            exerciseIndex: index,
                            fieldId: _exerciseFieldIds[index],
                            onDelete: () {
                              HapticFeedback.selectionClick();
                              _exerciseFieldIds.removeAt(index);
                              final updatedExercises = List<Exercise>.from(
                                state.newTraining.exercises,
                              )..removeAt(index);
                              context.read<TrainingCubit>().startNewTraining(
                                state.newTraining.copyWith(
                                  exercises: updatedExercises,
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(
                      onPressed: () {
                        if (_formKey.currentState?.saveAndValidate() ?? false) {
                          HapticFeedback.mediumImpact();
                          final values = _formKey.currentState!.value;
                          final training = state.newTraining.copyWith(
                            title: values['title'] as String,
                            description: values['description'] as String?,
                            exercises: [
                              for (
                                var index = 0;
                                index < state.newTraining.exercises.length;
                                index++
                              )
                                state.newTraining.exercises[index].copyWith(
                                  plannedSets:
                                      (values['sets_${_exerciseFieldIds[index]}']
                                              as num)
                                          .toInt(),
                                  reps:
                                      (values['reps_${_exerciseFieldIds[index]}']
                                              as num)
                                          .toInt(),
                                  kgs:
                                      (values['kgs_${_exerciseFieldIds[index]}']
                                              as num)
                                          .toDouble(),
                                ),
                            ],
                          );
                          if (training.id != null) {
                            context.read<TrainingCubit>().updateTraining(
                              training,
                            );
                          } else {
                            context.read<TrainingCubit>().addTraining(training);
                          }
                        }
                      },
                      child: Text(l10n.save),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
