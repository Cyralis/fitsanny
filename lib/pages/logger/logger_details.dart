import 'dart:core';
import 'dart:core' as core;
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:fitsanny/bloc/log/log_cubit.dart';
import 'package:fitsanny/components/labeled_field.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/log.dart';
import 'package:fitsanny/model/set.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/logger/add_exercise_page.dart';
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

  /// A save is in flight; a second tap must not store the log twice.
  bool _saving = false;

  /// Sets Sanny confirmed, as `<exerciseId>_<index>`. Progress only: saving
  /// keeps every set on screen.
  final core.Set<String> _logged = {};

  /// Names of exercises that are not in the training, by exercise id.
  final Map<int, String> _extraNames = {};

  @override
  void initState() {
    super.initState();
    LoggerState currentLoggerState = BlocProvider.of<LoggerCubit>(
      context,
    ).state;

    if (widget.logToEdit != null) {
      log = widget.logToEdit;
      // A log that is being edited is already logged.
      _logged.addAll(_keysOf(log!.sets));
      context.read<LoggerCubit>().loadTraining(widget.logToEdit!.trainingId);
      _loadExtraNames(log!.sets.map((s) => s.exerciseId));
    } else {
      // New Log
      if (currentLoggerState.training != null) {
        _initializeNewLog(currentLoggerState.training!);
      }
    }
  }

  static String _key(int exerciseId, int index) => '${exerciseId}_$index';

  /// Set keys in the order they are shown: exercise by exercise.
  static List<String> _keysOf(List<Set> sets) => [
    for (final entry in groupBy<Set, int>(sets, (s) => s.exerciseId).entries)
      for (var i = 0; i < entry.value.length; i++) _key(entry.key, i),
  ];

  Future<void> _loadExtraNames(Iterable<int> exerciseIds) async {
    final names = await context.read<LogCubit>().getExerciseNamesForExerciseIds(
      exerciseIds,
    );
    if (mounted && names.isNotEmpty) {
      setState(() => _extraNames.addAll(names));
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
    _saving = false;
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

  /// Opens the exercise picker and adds the chosen exercise to this log with
  /// sets prefilled from its last log.
  Future<void> _addExercise() async {
    HapticFeedback.selectionClick();
    final logCubit = context.read<LogCubit>();
    final picked = await Navigator.of(context, rootNavigator: true)
        .push<ExerciseName>(
          MaterialPageRoute(builder: (_) => const AddExercisePage()),
        );
    if (picked == null || !mounted || log == null) return;

    final previousSets = await logCubit.getLatestSetsForExerciseName(picked.id);
    if (!mounted || log == null) return;

    // Not in the training: the sets carry the negated exercise name id until
    // the log is saved, when the repository gives the exercise a row.
    final exerciseId = -picked.id;
    final empty = Set.empty(exerciseId: exerciseId);
    setState(() {
      _extraNames[exerciseId] = picked.name;
      log = log!.copyWith(
        sets: [
          ...log!.sets,
          for (var index = 0; index < 3; index++)
            empty.copyWith(
              reps: previousSets.isEmpty
                  ? empty.reps
                  : previousSets[math.min(index, previousSets.length - 1)].reps,
              kgs: previousSets.isEmpty
                  ? empty.kgs
                  : previousSets[math.min(index, previousSets.length - 1)].kgs,
            ),
        ],
      );
    });
  }

  /// Confirms the first set that is not logged yet, if its values are valid.
  void _logNextSet() {
    final formState = _formKey.currentState;
    if (formState == null || log == null) return;
    final next = _keysOf(
      log!.sets,
    ).firstWhereOrNull((k) => !_logged.contains(k));
    if (next == null) return;
    HapticFeedback.mediumImpact();
    final weight = formState.fields['kgs_$next'];
    final reps = formState.fields['reps_$next'];
    // Validate both, so both show their error.
    final valid = [weight?.validate() ?? true, reps?.validate() ?? true];
    if (valid.contains(false)) {
      _showInvalidNumber();
      return;
    }
    setState(() => _logged.add(next));
    // The last set is logged: that tap saves the log too.
    if (_keysOf(log!.sets).every(_logged.contains)) _save();
  }

  /// A set the user has changed by hand, as `kgs_<key>` or `reps_<key>`.
  /// Carry-forward leaves these alone.
  final core.Set<String> _touched = {};

  /// Sets of one exercise are numbered from 0 in the order they are shown.
  int _setCount(int exerciseId) =>
      log!.sets.where((s) => s.exerciseId == exerciseId).length;

  /// A change on one set applies to the later sets of the same exercise that
  /// are neither logged nor changed by hand. Saved values stay as they are.
  void _carryForward(int exerciseId, int index, String field, num? value) {
    _touched.add('${field}_${_key(exerciseId, index)}');
    // Still typing: nothing valid to carry yet.
    if (value == null) return;
    final fields = _formKey.currentState?.fields;
    if (fields == null) return;
    for (var next = index + 1; next < _setCount(exerciseId); next++) {
      final key = _key(exerciseId, next);
      if (_logged.contains(key) || _touched.contains('${field}_$key')) continue;
      fields['${field}_$key']?.didChange(value);
    }
  }

  void _showInvalidNumber() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.invalidNumber)),
      );
  }

  void _save() {
    if (_saving) return;
    HapticFeedback.mediumImpact();
    final formState = _formKey.currentState;
    if (formState == null || !formState.saveAndValidate()) {
      // Field errors are shown inline; the snackbar covers
      // sets scrolled out of view.
      _showInvalidNumber();
      return;
    }
    final temp = <String, Map<String, dynamic>>{};

    for (final entry in formState.fields.entries) {
      final match = RegExp(r'^(kgs|reps)_(-?\d+)_(\d+)$').firstMatch(entry.key);
      if (match == null) continue;

      final fieldType = match.group(1)!; // 'kgs' or 'reps'
      final exerciseId = match.group(2)!;
      final setIndex = match.group(3)!;

      final key = '${exerciseId}_$setIndex';

      temp.putIfAbsent(
        key,
        () => {'exerciseId': int.parse(exerciseId), 'kgs': null, 'reps': null},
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
      _saving = true;
      final date = formState.fields['date']?.value;
      final updatedLog = log!.copyWith(sets: sets, createdAt: date);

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
    final keys = _keysOf(log!.sets);
    final loggedCount = keys.where(_logged.contains).length;
    final currentKey = keys.firstWhereOrNull((k) => !_logged.contains(k));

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
                          _LogProgress(logged: loggedCount, total: keys.length),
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
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.md,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: AppSpacing.sm,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.sm,
                                      ),
                                      child: Text(
                                        exercise?.exerciseName ??
                                            _extraNames[exerciseId] ??
                                            l10n.unknownExercise,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                    const LoggerSetHeader(),
                                    ...sets.asMap().entries.map((setEntry) {
                                      final setIndex = setEntry.key;
                                      final set = setEntry.value;
                                      final key = _key(exerciseId, setIndex);
                                      return LoggerSetRow(
                                        idx: setIndex,
                                        exerciseId: exerciseId,
                                        reps: set.reps,
                                        kgs: set.kgs,
                                        logged: _logged.contains(key),
                                        current: key == currentKey,
                                        onUnlog: () =>
                                            setState(() => _logged.remove(key)),
                                        onKgsChanged: (value) => _carryForward(
                                          exerciseId,
                                          setIndex,
                                          'kgs',
                                          value,
                                        ),
                                        onRepsChanged: (value) => _carryForward(
                                          exerciseId,
                                          setIndex,
                                          'reps',
                                          value,
                                        ),
                                      );
                                    }),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.sm,
                                      ),
                                      child: Row(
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
                                                  final removed = _key(
                                                    exerciseId,
                                                    sets.length - 1,
                                                  );
                                                  setState(() {
                                                    log?.sets.removeAt(index);
                                                    _logged.remove(removed);
                                                    _touched
                                                      ..remove('kgs_$removed')
                                                      ..remove('reps_$removed');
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
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                          OutlinedButton.icon(
                            onPressed: _addExercise,
                            icon: const Icon(Icons.add),
                            label: Text(l10n.addExercise),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                const SizedBox(height: AppSpacing.md),
                // One filled button: Log set while sets are open, then Save.
                if (currentKey == null)
                  FilledButton(onPressed: _save, child: Text(l10n.save))
                else
                  Row(
                    spacing: AppSpacing.sm,
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _save,
                          child: Text(l10n.save),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: _logNextSet,
                          child: Text(l10n.logSet),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// "2 of 14 sets logged", its share, and a bar.
class _LogProgress extends StatelessWidget {
  const _LogProgress({required this.logged, required this.total});

  final int logged;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final share = total == 0 ? 0.0 : logged / total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                l10n.setsLoggedProgress(logged, total),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              NumberFormat.percentPattern(
                Localizations.localeOf(context).toString(),
              ).format(share),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        // The text above says it; the bar is for the eye.
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: LinearProgressIndicator(
              value: share,
              minHeight: 8,
              backgroundColor: theme.colorScheme.surfaceContainerHigh,
            ),
          ),
        ),
      ],
    );
  }
}
