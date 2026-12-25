import 'package:collection/collection.dart';
import 'package:fitsanny/bloc/log/log_cubit.dart';
import 'package:fitsanny/components/labeled_field.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/log.dart';
import 'package:fitsanny/model/set.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/logger/logger_cubit.dart';
import 'package:fitsanny/pages/logger/logger_set_row.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:intl/intl.dart';

class LoggerDetails extends StatefulWidget {
  final Log? logToEdit;
  const LoggerDetails({super.key, this.logToEdit});

  @override
  State<LoggerDetails> createState() => _LoggerDetailsState();
}

class _LoggerDetailsState extends State<LoggerDetails> {
  final GlobalKey<FormBuilderState> _formKey = GlobalKey<FormBuilderState>();
  Log? log;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    LoggerState currentLoggerState = BlocProvider.of<LoggerCubit>(
      context,
    ).state;

    if (widget.logToEdit != null) {
      log = widget.logToEdit;
      context.read<LoggerCubit>().loadTraining(widget.logToEdit!.trainingId);
    } else {
      // New Log
      if (currentLoggerState.training != null) {
        _initializeNewLog(currentLoggerState.training!);
      }
    }
  }

  Future<void> _initializeNewLog(Training training) async {
    setState(() {
      isLoading = true;
    });

    final logCubit = context.read<LogCubit>();
    final newSets = <Set>[];
    for (final exercise in training.exercises) {
      final previousSets = await logCubit.getLatestSetsForExerciseName(
        exercise.exerciseNameId,
      );
      for (var index = 0; index < exercise.plannedSets; index++) {
        final previousSet = previousSets.isEmpty
            ? null
            : previousSets[index < previousSets.length
                  ? index
                  : previousSets.length - 1];
        newSets.add(
          Set(
            exerciseId: exercise.id!,
            reps: previousSet?.reps ?? exercise.reps,
            kgs: previousSet?.kgs ?? exercise.kgs,
          ),
        );
      }
    }

    if (mounted) {
      setState(() {
        log = Log(
          trainingId: training.id!,
          sets: newSets,
          createdAt: DateTime.now(),
        );
        isLoading = false;
      });
    }
  }

  void _handleSaveComplete(bool success, {dynamic data}) {
    if (success) {
      Navigator.pop(context);
    } else if (data is Map && data['saved'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(
              context,
            )!.logSavedBackupFailed('${data['error']}'),
          ),
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading || log == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final Map<int, List<Set>> setsGroupedByExerciseId = groupBy<Set, int>(
      log!.sets,
      (Set set) => set.exerciseId,
    );

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: BlocBuilder<LoggerCubit, LoggerState>(
        builder: (context, loggerState) {
          return FormBuilder(
            key: _formKey,
            // A set that is removed and added again starts from what it shows.
            clearValueOnUnregister: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (loggerState is ChosenTraining &&
                    loggerState.training != null &&
                    loggerState.training!.id == log!.trainingId)
                  Expanded(
                    // Not a lazy list: saving reads every set from its field.
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.md,
                        children: [
                          LabeledField(
                            label: l10n.dateLabel,
                            child: FormBuilderDateTimePicker(
                              name: 'date',
                              initialValue: log?.createdAt ?? DateTime.now(),
                              inputType: InputType.date,
                              format: DateFormat.yMMMd(
                                Localizations.localeOf(context).toString(),
                              ),
                              decoration: const InputDecoration(
                                suffixIcon: Icon(Icons.calendar_today),
                              ),
                            ),
                          ),
                          ...setsGroupedByExerciseId.entries.map((entry) {
                            final exerciseId = entry.key;
                            final sets = entry.value;
                            // Null once removed from the training; the card
                            // stays so that saving keeps its sets.
                            final exercise = loggerState.training!.exercises
                                .firstWhereOrNull((e) => e.id == exerciseId);

                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: AppSpacing.sm,
                                  children: [
                                    Text(
                                      exercise?.exerciseName ??
                                          l10n.unknownExercise,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const LoggerSetHeader(),
                                    ...sets.asMap().entries.map((setEntry) {
                                      final setIndex = setEntry.key;
                                      final set = setEntry.value;
                                      return LoggerSetRow(
                                        idx: setIndex,
                                        exerciseId: exerciseId,
                                        reps: set.reps,
                                        kgs: set.kgs,
                                      );
                                    }),
                                    Row(
                                      spacing: AppSpacing.sm,
                                      children: [
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: () {
                                              int index = (log?.sets ?? [])
                                                  .lastIndexWhere(
                                                    (s) =>
                                                        s.exerciseId ==
                                                        exerciseId,
                                                  );
                                              if (index >= 0) {
                                                setState(() {
                                                  log?.sets.removeAt(index);
                                                });
                                              }
                                            },
                                            child: Text(l10n.removeSet),
                                          ),
                                        ),
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: () {
                                              final existingSets =
                                                  (log?.sets ?? [])
                                                      .where(
                                                        (set) =>
                                                            set.exerciseId ==
                                                            exerciseId,
                                                      )
                                                      .toList();
                                              final lastSet =
                                                  existingSets.isEmpty
                                                  ? null
                                                  : existingSets.last;
                                              setState(() {
                                                log = log?.copyWith(
                                                  sets: [
                                                    ...(log?.sets ?? []),
                                                    Set(
                                                      exerciseId: exerciseId,
                                                      reps:
                                                          lastSet?.reps ??
                                                          exercise?.reps ??
                                                          0,
                                                      kgs:
                                                          lastSet?.kgs ??
                                                          exercise?.kgs ??
                                                          0,
                                                    ),
                                                  ],
                                                );
                                              });
                                            },
                                            child: Text(l10n.addSet),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  )
                else
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    final formState = _formKey.currentState;
                    if (formState == null || !formState.saveAndValidate()) {
                      // Field errors are shown inline; the snackbar covers
                      // sets scrolled out of view.
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(content: Text(l10n.invalidNumber)),
                        );
                      return;
                    }
                    final temp = <String, Map<String, dynamic>>{};

                    for (final entry in formState.fields.entries) {
                      final match = RegExp(
                        r'^(kgs|reps)_(\d+)_(\d+)$',
                      ).firstMatch(entry.key);
                      if (match == null) continue;

                      final fieldType = match.group(1)!; // 'kgs' or 'reps'
                      final exerciseId = match.group(2)!;
                      final setIndex = match.group(3)!;

                      final key = '${exerciseId}_$setIndex';

                      temp.putIfAbsent(
                        key,
                        () => {
                          'exerciseId': int.parse(exerciseId),
                          'kgs': null,
                          'reps': null,
                        },
                      );

                      temp[key]![fieldType] = entry.value.value;
                    }

                    // Validated above: every stepper holds a non-null value.
                    final sets = temp.values.map((m) {
                      return Set(
                        exerciseId: m['exerciseId'] as int,
                        kgs: (m['kgs'] as num).toDouble(),
                        reps: (m['reps'] as num).toInt(),
                      );
                    }).toList();

                    if (log != null) {
                      final date = formState.fields['date']?.value;
                      final updatedLog = log!.copyWith(
                        sets: sets,
                        createdAt: date,
                      );

                      if (widget.logToEdit != null) {
                        context.read<LogCubit>().updateLog(
                          updatedLog,
                          onComplete: _handleSaveComplete,
                        );
                      } else {
                        context.read<LogCubit>().addLogs([
                          updatedLog,
                        ], onComplete: _handleSaveComplete);
                      }
                    }
                  },
                  child: Text(l10n.save),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
