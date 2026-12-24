import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/pages/training/exercise_row.dart';
import 'package:flutter/material.dart';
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
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        context.read<TrainingCubit>().loadTrainings();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context)!.addTraining)),
        body: BlocConsumer<TrainingCubit, TrainingState>(
          listener: (context, state) {
            if (state is TrainingsLoaded) {
              context.go('/training');
            } else if (state is TrainingsError) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(state.message)));
            }
          },
          builder: (context, state) {
            if (state is! NewTraining) {
              return Center(child: Text(AppLocalizations.of(context)!.loading));
            }
            _syncExerciseFieldIds(state.newTraining.exercises.length);

            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: FormBuilder(
                key: _formKey,
                child: Column(
                  children: [
                    FormBuilderTextField(
                      name: 'title',
                      initialValue: state.newTraining.title,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context)!.titleLabel,
                      ),
                      onChanged: (value) {
                        context.read<TrainingCubit>().startNewTraining(
                          state.newTraining.copyWith(title: value),
                        );
                      },
                      validator: FormBuilderValidators.required(),
                    ),
                    SizedBox(height: 16),
                    FormBuilderTextField(
                      name: 'description',
                      initialValue: state.newTraining.description,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(
                          context,
                        )!.descriptionLabel,
                      ),
                      onChanged: (value) {
                        context.read<TrainingCubit>().startNewTraining(
                          state.newTraining.copyWith(description: value),
                        );
                      },
                    ),
                    SizedBox(height: 16),
                    Expanded(
                      child: ReorderableListView.builder(
                        buildDefaultDragHandles: false,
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
                          return Row(
                            key: ValueKey(_exerciseFieldIds[index]),
                            children: [
                              ReorderableDragStartListener(
                                index: index,
                                child: IconButton(
                                  tooltip: AppLocalizations.of(
                                    context,
                                  )!.reorderExerciseTooltip,
                                  onPressed: () {},
                                  icon: const Icon(Icons.drag_handle),
                                ),
                              ),
                              Expanded(
                                child: ExerciseRow(
                                  exerciseIndex: index,
                                  fieldId: _exerciseFieldIds[index],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () {
                                  _exerciseFieldIds.removeAt(index);
                                  final updatedExercises = List<Exercise>.from(
                                    state.newTraining.exercises,
                                  )..removeAt(index);
                                  context
                                      .read<TrainingCubit>()
                                      .startNewTraining(
                                        state.newTraining.copyWith(
                                          exercises: updatedExercises,
                                        ),
                                      );
                                },
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        _exerciseFieldIds.add(_nextExerciseFieldId++);
                        context.read<TrainingCubit>().addExerciseToNewTraining(
                          Exercise(exerciseNameId: 0, reps: 0, kgs: 0.0),
                        );
                      },
                      child: Text(AppLocalizations.of(context)!.addExercise),
                    ),
                    SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState?.saveAndValidate() ?? false) {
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
                      child: Text(AppLocalizations.of(context)!.save),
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
