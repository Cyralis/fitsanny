import 'dart:async';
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
import 'package:fitsanny/pages/logger/logger_dock.dart';
import 'package:fitsanny/pages/logger/logger_set_row.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:intl/intl.dart';

/// A full-screen page: no bottom bar while a log is open. The set values live
/// in [log]; the dock edits one set at a time and writes through to it.
class LoggerDetails extends StatefulWidget {
  final Log? logToEdit;

  /// The clock the lockouts read; tests replace it.
  @visibleForTesting
  final DateTime Function() now;

  const LoggerDetails({super.key, this.logToEdit, this.now = DateTime.now});

  @override
  State<LoggerDetails> createState() => _LoggerDetailsState();
}

class _LoggerDetailsState extends State<LoggerDetails> {
  final GlobalKey<FormBuilderState> _formKey = GlobalKey<FormBuilderState>();
  Log? log;
  bool isLoading = false;

  /// A save is in flight; a second tap must not store the log twice.
  bool _saving = false;

  /// Taps on the dock's button before this time are ignored. Set to 250 ms
  /// after Log set / Update set, and to 500 ms once the button is Save log,
  /// which sits where the last Log set was: a double tap must not save.
  /// Compared at tap time; no timer, no rebuild, the button is never dimmed.
  DateTime _lockUntil = DateTime.fromMillisecondsSinceEpoch(0);

  bool get _locked => widget.now().isBefore(_lockUntil);

  void _lockFor(int milliseconds) =>
      _lockUntil = widget.now().add(Duration(milliseconds: milliseconds));

  /// Sets Sanny confirmed, as `<exerciseId>_<index>`. Progress only: saving
  /// keeps every set on screen.
  final core.Set<String> _logged = {};

  /// Sets that were logged before this screen opened (an edited log).
  final core.Set<String> _alreadySaved = {};

  /// The set the dock edits, as `<exerciseId>_<index>`. Null: the first set
  /// that is not logged yet.
  String? _selected;

  /// Rows, to scroll the set the dock opens on into view.
  final Map<String, GlobalKey> _rowKeys = {};

  /// Names of exercises that are not in the training, by exercise id.
  final Map<int, String> _extraNames = {};

  /// What the last Log set changed in later sets (see [_setChanged]), by
  /// `<field>_<source key>`: the sets the carry wrote to.
  final Map<String, core.Set<String>> _carried = {};

  /// What those sets held before the carry, by `<field>_<set key>`.
  final Map<String, num> _carriedFrom = {};

  /// Times the carry flashed a row, by set key.
  final Map<String, int> _pulses = {};

  /// Shown in the dock for 2.5 s after a set is logged, and spoken instead.
  String? _caption;
  String? _announcement;
  Timer? _beatTimer;

  /// The set whose value was refused by Log set or Save; the dock says so
  /// in its title row until the set changes.
  String? _invalidKey;

  /// The dock, to put a snackbar above it.
  final GlobalKey _dockBox = GlobalKey();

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
      _alreadySaved.addAll(_logged);
      context.read<LoggerCubit>().loadTraining(widget.logToEdit!.trainingId);
      _loadExtraNames(log!.sets.map((s) => s.exerciseId));
    } else {
      // New Log
      if (currentLoggerState.training != null) {
        _initializeNewLog(currentLoggerState.training!);
      }
    }
  }

  /// Kept for [dispose]: the messenger belongs to the app, and the context
  /// is no place to look it up once this screen is gone.
  ScaffoldMessengerState? _messenger;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
  }

  @override
  void dispose() {
    _beatTimer?.cancel();
    // An Undo that outlives the screen would do nothing.
    _undoSerial++;
    if (_undoBar != null) _messenger?.hideCurrentSnackBar();
    super.dispose();
  }

  static String _key(int exerciseId, int index) => '${exerciseId}_$index';

  /// Set keys in the order they are shown: exercise by exercise.
  static List<String> _keysOf(List<Set> sets) => [
    for (final entry in groupBy<Set, int>(sets, (s) => s.exerciseId).entries)
      for (var i = 0; i < entry.value.length; i++) _key(entry.key, i),
  ];

  /// Where each set key sits in `log.sets`.
  Map<String, int> _indexByKey() {
    final counts = <int, int>{};
    final result = <String, int>{};
    for (var i = 0; i < log!.sets.length; i++) {
      final exerciseId = log!.sets[i].exerciseId;
      final n = counts[exerciseId] ?? 0;
      counts[exerciseId] = n + 1;
      result[_key(exerciseId, n)] = i;
    }
    return result;
  }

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

  /// The set the dock edits: the one tapped, else the first one not logged.
  String? _dockKey(List<String> keys) =>
      _selected != null && keys.contains(_selected)
      ? _selected
      : keys.firstWhereOrNull((k) => !_logged.contains(k));

  /// Scrolls a row into view once the list has been laid out again.
  void _reveal(String? key) {
    if (key == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final rowContext = _rowKeys[key]?.currentContext;
      if (!mounted || rowContext == null) return;
      Scrollable.ensureVisible(
        rowContext,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  void _select(String key) {
    setState(() {
      _selected = key;
      _caption = null;
      _invalidKey = null;
    });
    _reveal(key);
  }

  /// The name of an exercise of this log.
  String _exerciseName(int exerciseId) {
    final loggerState = context.read<LoggerCubit>().state;
    final name = loggerState is ChosenTraining
        ? loggerState.training?.exercises
              .firstWhereOrNull((e) => e.id == exerciseId)
              ?.exerciseName
        : null;
    return name ?? _extraNames[exerciseId] ?? '';
  }

  /// The later sets whose [field] the carry changed since [key] was edited,
  /// as positions in their exercise. Sets that were logged or edited by hand
  /// since, and sets that ended up with the value they had, do not count.
  List<int> _takeCarried(
    String field,
    String key,
    Map<String, int> indexByKey,
  ) {
    final targets = _carried.remove('${field}_$key') ?? const <String>{};
    final changed = <int>[];
    for (final target in targets) {
      final before = _carriedFrom.remove('${field}_$target');
      final i = indexByKey[target];
      if (i == null ||
          _logged.contains(target) ||
          _touched.contains('${field}_$target')) {
        continue;
      }
      final now = field == 'kgs' ? log!.sets[i].kgs : log!.sets[i].reps;
      if (before != null && now != before) {
        changed.add(int.parse(target.substring(target.lastIndexOf('_') + 1)));
      }
    }
    return changed..sort();
  }

  /// "2–3", "1, 3" or a lone "2"; spoken when [l10n] is given.
  static String _range(List<int> indexes, [AppLocalizations? l10n]) {
    final numbers = [for (final i in indexes) i + 1];
    if (numbers.length == 1) return '${numbers.first}';
    final contiguous = numbers.indexed.every(
      (e) => e.$1 == 0 || e.$2 == numbers[e.$1 - 1] + 1,
    );
    if (!contiguous) return numbers.join(', ');
    return l10n?.setsRangeSpoken(numbers.first, numbers.last) ??
        '${numbers.first}–${numbers.last}';
  }

  /// The caption, and the same said aloud, for what the carry changed; null
  /// when it changed nothing.
  ({String caption, String spoken})? _carryText(
    AppLocalizations l10n,
    Set source,
    List<int> kgs,
    List<int> reps,
  ) {
    if (kgs.isEmpty && reps.isEmpty) return null;
    final both = kgs.isNotEmpty && reps.isNotEmpty;
    if (both && !const ListEquality<int>().equals(kgs, reps)) {
      final sets = ({...kgs, ...reps}.toList()..sort());
      return (
        caption: l10n.captionAlsoChanged(_range(sets)),
        spoken: l10n.announceAlsoChanged(_range(sets, l10n)),
      );
    }
    final sets = kgs.isNotEmpty ? kgs : reps;
    final what = both
        ? l10n.captionWeightReps(source.kgs, source.reps)
        : kgs.isNotEmpty
        ? l10n.captionWeight(source.kgs)
        : l10n.captionReps(source.reps);
    return (
      caption: l10n.captionAlsoSet(_range(sets), what),
      spoken: l10n.announceAlsoSet(_range(sets, l10n), what),
    );
  }

  /// Confirms the set the dock shows, if its values are valid.
  void _logSet(String key) {
    final fields = _formKey.currentState?.fields;
    if (fields == null || log == null || _locked) return;
    HapticFeedback.mediumImpact();
    // Validate both, so both show their error.
    final valid = [
      fields['kgs_$key']?.validate() ?? true,
      fields['reps_$key']?.validate() ?? true,
    ];
    if (valid.contains(false)) {
      _showInvalidNumber();
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final indexByKey = _indexByKey();
    final source = log!.sets[indexByKey[key]!];
    final carriedKgs = _takeCarried('kgs', key, indexByKey);
    final carriedReps = _takeCarried('reps', key, indexByKey);
    final carry = _logged.contains(key)
        ? null
        : _carryText(l10n, source, carriedKgs, carriedReps);
    final keys = _keysOf(log!.sets);
    final loggedAfter = {..._logged, key};
    final next = keys.firstWhereOrNull((k) => !loggedAfter.contains(k));
    final nextSet = next == null ? null : log!.sets[indexByKey[next]!];
    setState(() {
      _logged.add(key);
      _selected = null;
      // Only the rows the carry changed flash.
      for (final i in {...carriedKgs, ...carriedReps}) {
        final row = _key(_exerciseIdOf(key), i);
        _pulses[row] = (_pulses[row] ?? 0) + 1;
      }
      // Gone after 2.5 s; with no next set the dock is Save log, no caption.
      _caption = nextSet == null ? null : carry?.caption;
      _announcement = [
        l10n.announceSetLogged(_numberOf(key), source.kgs, source.reps),
        ?carry?.spoken,
        if (nextSet == null)
          l10n.announceAllSetsLogged
        else
          l10n.announceNextSet(
            _exerciseName(nextSet.exerciseId),
            _numberOf(next!),
            nextSet.kgs,
            nextSet.reps,
          ),
      ].join(' ');
    });
    _beatTimer?.cancel();
    _beatTimer = Timer(const Duration(milliseconds: 2500), () {
      if (!mounted) return;
      setState(() {
        _caption = null;
        _announcement = null;
      });
    });
    // Undo would delete what was just logged.
    if (_undoAddKey == key) _hideUndo();
    // Save log takes the place of the Log set that was just tapped.
    _lockFor(keys.every(_logged.contains) ? 500 : 250);
    _reveal(_dockKey(keys));
  }

  static int _exerciseIdOf(String key) =>
      int.parse(key.substring(0, key.lastIndexOf('_')));

  /// The position of a set in its exercise, from 1.
  static int _numberOf(String key) =>
      int.parse(key.substring(key.lastIndexOf('_') + 1)) + 1;

  /// A set the user has changed by hand, as `kgs_<key>` or `reps_<key>`.
  /// Carry-forward leaves these alone.
  final core.Set<String> _touched = {};

  /// Sets of one exercise are numbered from 0 in the order they are shown.
  int _setCount(int exerciseId) =>
      log!.sets.where((s) => s.exerciseId == exerciseId).length;

  /// The dock changed a set. The value is kept on the set, and applies to the
  /// later sets of the same exercise that are neither logged nor changed by
  /// hand. Logged values stay as they are.
  void _setChanged(int exerciseId, int index, String field, num? value) {
    _touched.add('${field}_${_key(exerciseId, index)}');
    // Still typing: nothing valid to keep or carry yet.
    if (value == null) return;
    _invalidKey = null;
    final indexByKey = _indexByKey();
    final sets = [...log!.sets];
    void write(String key) {
      final i = indexByKey[key]!;
      sets[i] = field == 'kgs'
          ? sets[i].copyWith(kgs: value.toDouble())
          : sets[i].copyWith(reps: value.toInt());
    }

    write(_key(exerciseId, index));
    final carried = _carried.putIfAbsent(
      '${field}_${_key(exerciseId, index)}',
      () => {},
    );
    for (var next = index + 1; next < _setCount(exerciseId); next++) {
      final key = _key(exerciseId, next);
      if (_logged.contains(key) || _touched.contains('${field}_$key')) continue;
      final i = indexByKey[key]!;
      // What the set held before the carry, to show only what changed.
      _carriedFrom.putIfAbsent(
        '${field}_$key',
        () => field == 'kgs' ? sets[i].kgs : sets[i].reps,
      );
      carried.add(key);
      write(key);
    }
    setState(() => log = log!.copyWith(sets: sets));
  }

  /// The dock names the problem in its title row; nothing else moves.
  void _showInvalidNumber() {
    final key = _dockKey(_keysOf(log!.sets));
    setState(() => _invalidKey = key);
  }

  void _save() {
    if (_saving) return;
    HapticFeedback.mediumImpact();
    final formState = _formKey.currentState;
    // Only the dock and the date are fields; every other set is valid.
    if (formState == null || !formState.saveAndValidate()) {
      _showInvalidNumber();
      return;
    }
    if (log == null) return;

    // Exercise by exercise, as shown.
    final sets = [
      for (final group in groupBy<Set, int>(
        log!.sets,
        (s) => s.exerciseId,
      ).values)
        for (final set in group)
          Set(exerciseId: set.exerciseId, kgs: set.kgs, reps: set.reps),
    ];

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

  /// Save log, unless it was tapped as the last set was being logged.
  void _saveFromDock() {
    if (!_locked) _save();
  }

  /// Sets logged on this screen, which leaving would lose.
  int get _unsavedLoggedCount => _logged.difference(_alreadySaved).length;

  /// Back with logged sets asks first. Dismissing the dialog keeps logging.
  Future<void> _confirmDiscard() async {
    final l10n = AppLocalizations.of(context)!;
    final count = _unsavedLoggedCount;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.discardLogTitle),
        content: Text(l10n.discardLogBody(count)),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.discardLog),
          ),
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.keepLogging),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.pop(context);
  }

  /// The set Undo of the snackbar on screen adds, if it is an add. Cleared
  /// when that snackbar closes, however it does.
  String? _undoAddKey;

  /// The Undo snackbar on screen, and which [_showUndo] call made it.
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _undoBar;
  int _undoSerial = 0;

  void _hideUndo() {
    _undoSerial++; // an Undo still waiting for its frame is dropped
    _undoAddKey = null;
    if (_undoBar != null) _messenger?.hideCurrentSnackBar();
  }

  /// A snackbar with Undo for 5 s, above the dock and never over Log set.
  /// [addKey] is the set it undoes, when it is an add.
  ///
  /// The dock changes height with the change the snackbar reports (the last
  /// Log set becomes Save log, and + Set turns it back), so the dock is
  /// measured after the next frame, not now.
  void _showUndo(String message, VoidCallback onUndo, {String? addKey}) {
    final serial = ++_undoSerial;
    _undoAddKey = addKey;
    final messenger = _messenger;
    messenger?.hideCurrentSnackBar();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || serial != _undoSerial || messenger == null) return;
      final dock = (_dockBox.currentContext?.findRenderObject() as RenderBox?)
          ?.size
          .height;
      final bar = messenger.showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          // Needed so the 5 s Undo window expires: Flutter 3.44 defaults
          // persist to true when there is an action.
          persist: false,
          margin: EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            (dock ?? 0) + AppSpacing.sm,
          ),
          action: SnackBarAction(
            label: AppLocalizations.of(context)!.undoAction,
            onPressed: onUndo,
          ),
        ),
      );
      _undoBar = bar;
      bar.closed.then((_) {
        if (identical(_undoBar, bar)) _undoBar = null;
        // A newer Undo owns [_undoAddKey] by now.
        if (serial == _undoSerial) _undoAddKey = null;
      });
    });
    // Without a frame there is no post-frame callback.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Does [key] belong to [exerciseId]? Keys are `<id>_<n>`, or
  /// `kgs_<id>_<n>` and `reps_<id>_<n>` for hand-made changes.
  static bool _ofExercise(String key, int exerciseId) {
    final owner = key.substring(0, key.lastIndexOf('_'));
    return owner == '$exerciseId' || owner.endsWith('_$exerciseId');
  }

  /// Keeps the keys of the sets from [from] on (selection, logged, touched)
  /// with their sets when one is taken out ([delta] -1) or put back (+1).
  void _shiftKeys(int exerciseId, int from, int delta) {
    String shift(String key) {
      if (!_ofExercise(key, exerciseId)) return key;
      final cut = key.lastIndexOf('_');
      final index = int.parse(key.substring(cut + 1));
      return index < from ? key : '${key.substring(0, cut)}_${index + delta}';
    }

    final logged = _logged.map(shift).toList();
    final touched = _touched.map(shift).toList();
    final saved = _alreadySaved.map(shift).toList();
    _logged
      ..clear()
      ..addAll(logged);
    _alreadySaved
      ..clear()
      ..addAll(saved);
    _touched
      ..clear()
      ..addAll(touched);
    if (_selected != null) _selected = shift(_selected!);
    if (_invalidKey != null) _invalidKey = shift(_invalidKey!);
    // What the carry wrote is told by set key, and the keys just moved: drop
    // it rather than name the wrong sets in the next caption.
    _carried.removeWhere((key, _) => _ofExercise(key, exerciseId));
    _carriedFrom.removeWhere((key, _) => _ofExercise(key, exerciseId));
  }

  /// Where set [index] of an exercise sits in `log.sets`; the end of the
  /// exercise when [index] is its set count.
  int _position(int exerciseId, int index) {
    final at = <int>[
      for (var i = 0; i < log!.sets.length; i++)
        if (log!.sets[i].exerciseId == exerciseId) i,
    ];
    return index < at.length ? at[index] : at.last + 1;
  }

  /// Takes set [index] of an exercise out and returns what Undo needs.
  /// The sets after it move up: their keys follow.
  ({Set set, bool touchedKgs, bool touchedReps, bool wasSaved}) _dropSet(
    int exerciseId,
    int index,
  ) {
    final key = _key(exerciseId, index);
    final position = _position(exerciseId, index);
    final removed = log!.sets[position];
    final touchedKgs = _touched.contains('kgs_$key');
    final touchedReps = _touched.contains('reps_$key');
    final wasSaved = _alreadySaved.contains(key);
    setState(() {
      log = log!.copyWith(sets: [...log!.sets]..removeAt(position));
      _logged.remove(key);
      _alreadySaved.remove(key);
      _touched
        ..remove('kgs_$key')
        ..remove('reps_$key');
      if (_selected == key) _selected = null;
      _shiftKeys(exerciseId, index + 1, -1);
    });
    return (
      set: removed,
      touchedKgs: touchedKgs,
      touchedReps: touchedReps,
      wasSaved: wasSaved,
    );
  }

  /// Puts a set back where it was, with the values it had.
  void _restoreSet(
    int exerciseId,
    int index,
    ({Set set, bool touchedKgs, bool touchedReps, bool wasSaved}) dropped,
  ) {
    final position = _position(exerciseId, index);
    setState(() {
      _shiftKeys(exerciseId, index, 1);
      log = log!.copyWith(sets: [...log!.sets]..insert(position, dropped.set));
      final key = _key(exerciseId, index);
      if (dropped.touchedKgs) _touched.add('kgs_$key');
      if (dropped.touchedReps) _touched.add('reps_$key');
      if (dropped.wasSaved) _alreadySaved.add(key);
    });
  }

  void _removeSet(int exerciseId, int index, String exerciseName) {
    final dropped = _dropSet(exerciseId, index);
    _showUndo(
      AppLocalizations.of(context)!.setRemovedFrom(index + 1, exerciseName),
      () {
        if (mounted) _restoreSet(exerciseId, index, dropped);
      },
    );
  }

  void _addSet(int exerciseId, Training? training, String exerciseName) {
    final exercise = training?.exercises.firstWhereOrNull(
      (e) => e.id == exerciseId,
    );
    final lastSet = log!.sets.lastWhereOrNull(
      (s) => s.exerciseId == exerciseId,
    );
    final index = _setCount(exerciseId);
    final key = _key(exerciseId, index);
    final position = _position(exerciseId, index);
    // Copies the last set; the dock stays where it was.
    setState(() {
      log = log!.copyWith(
        sets: [
          ...log!.sets.take(position),
          Set(
            exerciseId: exerciseId,
            reps: lastSet?.reps ?? exercise?.reps ?? 0,
            kgs: lastSet?.kgs ?? exercise?.kgs ?? 0,
          ),
          ...log!.sets.skip(position),
        ],
      );
    });
    _showUndo(
      AppLocalizations.of(context)!.setAddedTo(index + 1, exerciseName),
      () {
        // Once logged, Undo would delete logged data.
        if (mounted &&
            !_logged.contains(key) &&
            _setCount(exerciseId) > index) {
          _dropSet(exerciseId, index);
        }
      },
      addKey: key,
    );
  }

  @override
  Widget build(BuildContext context) {
    // The arrow in the app bar, system back and Esc all pop through here.
    return PopScope(
      canPop: _unsavedLoggedCount == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    if (isLoading || log == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final setsGroupedByExerciseId = groupBy<Set, int>(
      log!.sets,
      (Set set) => set.exerciseId,
    );
    final keys = _keysOf(log!.sets);
    final loggedCount = keys.where(_logged.contains).length;
    final allLogged = loggedCount == keys.length;
    final nextKey = keys.firstWhereOrNull((k) => !_logged.contains(k));
    final dockKey = _dockKey(keys);

    return BlocBuilder<LoggerCubit, LoggerState>(
      builder: (context, loggerState) {
        final training =
            loggerState is ChosenTraining &&
                loggerState.training != null &&
                loggerState.training!.id == log!.trainingId
            ? loggerState.training!
            : null;
        String exerciseName(int exerciseId) =>
            training?.exercises
                .firstWhereOrNull((e) => e.id == exerciseId)
                ?.exerciseName ??
            _extraNames[exerciseId] ??
            l10n.unknownExercise;

        LoggerDockSet? dockSet;
        final cards = <Widget>[];
        for (final entry in setsGroupedByExerciseId.entries) {
          final exerciseId = entry.key;
          final sets = entry.value;
          final rows = <Widget>[];
          for (var setIndex = 0; setIndex < sets.length; setIndex++) {
            final set = sets[setIndex];
            final key = _key(exerciseId, setIndex);
            if (key == dockKey) {
              dockSet = LoggerDockSet(
                fieldKey: key,
                exerciseName: exerciseName(exerciseId),
                number: setIndex + 1,
                countInExercise: sets.length,
                kgs: set.kgs,
                reps: set.reps,
                logged: _logged.contains(key),
                onKgsChanged: (value) =>
                    _setChanged(exerciseId, setIndex, 'kgs', value),
                onRepsChanged: (value) =>
                    _setChanged(exerciseId, setIndex, 'reps', value),
                onLog: () => _logSet(key),
                onUnlog: () => setState(() {
                  _logged.remove(key);
                  _caption = null;
                }),
                invalid: _invalidKey == key,
                onRemove: !_logged.contains(key) && sets.length >= 2
                    ? () => _removeSet(
                        exerciseId,
                        setIndex,
                        exerciseName(exerciseId),
                      )
                    : null,
              );
            }
            rows.add(
              LoggerSetRow(
                key: _rowKeys.putIfAbsent(key, () => GlobalKey()),
                idx: setIndex,
                reps: set.reps,
                kgs: set.kgs,
                logged: _logged.contains(key),
                next: key == nextKey,
                selected: key == dockKey,
                carryPulse: _pulses[key] ?? 0,
                onTap: () => _select(key),
              ),
            );
          }
          cards.add(
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.sm,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: AppSpacing.sm),
                            child: Text(
                              exerciseName(exerciseId),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: l10n.addSetTo(exerciseName(exerciseId)),
                          excludeSemantics: true,
                          onTap: () => _addSet(
                            exerciseId,
                            training,
                            exerciseName(exerciseId),
                          ),
                          child: TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(64, 48),
                            ),
                            onPressed: () => _addSet(
                              exerciseId,
                              training,
                              exerciseName(exerciseId),
                            ),
                            child: Text(l10n.addSetButton),
                          ),
                        ),
                      ],
                    ),
                    ...rows,
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(training?.title ?? ''),
            actions: [
              // Until every set is logged; then the dock saves.
              if (training != null && !allLogged)
                TextButton(onPressed: _save, child: Text(l10n.save)),
            ],
          ),
          // The body shrinks with the keyboard, and the dock with it.
          body: training == null
              ? const Center(child: CircularProgressIndicator())
              : FormBuilder(
                  key: _formKey,
                  // A set that is shown in the dock again starts from what the
                  // set holds.
                  clearValueOnUnregister: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        // Not a lazy list: scrolling to a row needs its context.
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpacing.md,
                            children: [
                              ...cards,
                              OutlinedButton.icon(
                                onPressed: _addExercise,
                                icon: const Icon(Icons.add),
                                label: Text(l10n.addExercise),
                              ),
                              LabeledField(
                                label: l10n.dateLabel,
                                child: FormBuilderDateTimePicker(
                                  name: 'date',
                                  initialValue:
                                      log?.createdAt ?? DateTime.now(),
                                  inputType: InputType.date,
                                  format: DateFormat.yMMMd(
                                    Localizations.localeOf(context).toString(),
                                  ),
                                  decoration: const InputDecoration(
                                    suffixIcon: Icon(Icons.calendar_today),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      LoggerDock(
                        key: _dockBox,
                        logged: loggedCount,
                        total: keys.length,
                        segments: [
                          for (final entry in setsGroupedByExerciseId.entries)
                            [
                              for (var i = 0; i < entry.value.length; i++)
                                _logged.contains(_key(entry.key, i)),
                            ],
                        ],
                        set: dockSet,
                        caption: _caption,
                        announcement: _announcement,
                        onSave: _saveFromDock,
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
