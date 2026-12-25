import 'package:bloc_test/bloc_test.dart';
import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/log/log_cubit.dart';
import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/log.dart';
import 'package:fitsanny/model/recent_exercise.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fitsanny/model/set.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/logger/logger_cubit.dart';
import 'package:fitsanny/pages/logger/logger_details.dart';
import 'package:fitsanny/pages/logger/logger_dock.dart';
import 'package:fitsanny/pages/logger/logger_set_row.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:fitsanny/l10n/app_localizations.dart';

// Fake Cubits
class FakeLoggerCubit extends Cubit<LoggerState> implements LoggerCubit {
  FakeLoggerCubit(super.state);

  @override
  void chooseTraining(Training training) {}

  @override
  Future<void> loadTraining(int trainingId) async {}

  @override
  void clearTraining() {}
}

class FakeLogCubit extends Cubit<LogState> implements LogCubit {
  final Map<int, List<Set>> latestSetsByExerciseName;
  final List<RecentExercise> recentExercises;
  final Map<int, String> exerciseNames;
  List<Log>? savedLogs;

  FakeLogCubit(
    super.state, {
    this.latestSetsByExerciseName = const {},
    this.recentExercises = const [],
    this.exerciseNames = const {},
  });

  @override
  Future<List<RecentExercise>> getRecentExercises({int limit = 5}) async =>
      recentExercises;

  @override
  Future<Map<int, String>> getExerciseNamesForExerciseIds(
    Iterable<int> exerciseIds,
  ) async => {
    for (final id in exerciseIds)
      if (exerciseNames.containsKey(id)) id: exerciseNames[id]!,
  };

  @override
  Future<void> addLogs(
    List<Log> logs, {
    Function(bool, {dynamic data})? onComplete,
  }) async {
    savedLogs = logs;
  }

  @override
  Future<void> updateLog(
    Log log, {
    Function(bool, {dynamic data})? onComplete,
  }) async {
    savedLogs = [log];
  }

  @override
  Future<void> loadLogs(
    int trainingId, {
    Function(bool, {dynamic data})? onComplete,
  }) async {}

  @override
  Future<void> loadLogsTimeSpan(
    DateTime start,
    DateTime end, {
    Function(bool, {dynamic data})? onComplete,
  }) async {}

  @override
  Future<List<Set>> getLatestSetsForExerciseName(int exerciseNameId) async =>
      latestSetsByExerciseName[exerciseNameId] ?? [];
}

class FakeExerciseNameCubit extends MockCubit<ExerciseNamesState>
    implements ExerciseNameCubit {}

Future<FakeLogCubit> _pumpNewLog(
  WidgetTester tester,
  Training training,
  Size size, {
  FakeLogCubit? log,
  DateTime Function()? now,
  Locale? locale,
}) async {
  // Default: every tap is a second after the last, past the lockouts.
  var tick = DateTime(2026, 12, 25);
  now ??= () => tick = tick.add(const Duration(seconds: 1));
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final logCubit = log ?? FakeLogCubit(LogInitial());
  final exerciseNames = FakeExerciseNameCubit();
  when(() => exerciseNames.state).thenReturn(
    const ExerciseNamesLoaded([
      ExerciseName(id: 5, name: 'Dips'),
      ExerciseName(id: 6, name: 'Face pull'),
    ]),
  );
  when(exerciseNames.loadExerciseNames).thenAnswer((_) async {});
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<LoggerCubit>.value(
          value: FakeLoggerCubit(ChosenTraining(training: training)),
        ),
        BlocProvider<LogCubit>.value(value: logCubit),
        BlocProvider<ExerciseNameCubit>.value(value: exerciseNames),
      ],
      child: MaterialApp(
        theme: appTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LoggerDetails(now: now),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return logCubit;
}

Training _legs({int plannedSets = 2}) => Training(
  id: 1,
  title: 'Legs',
  exercises: [
    Exercise(
      id: 1,
      exerciseNameId: 1,
      exerciseName: 'Squat',
      reps: 5,
      kgs: 20,
      plannedSets: plannedSets,
    ),
  ],
);

/// The weight and reps fields of the dock, in that order.
List<Finder> _dockFields(WidgetTester tester) {
  final fields = find.descendant(
    of: find.byType(LoggerDock),
    matching: find.byType(TextField),
  );
  return [fields.at(0), fields.at(1)];
}

/// The + buttons of the dock: weight, then reps.
Finder _dockIncrease() => find.descendant(
  of: find.byType(LoggerDock),
  matching: find.byTooltip('Increase'),
);

/// Sets logged and total, as the dock's progress line draws them.
(int, int) _progress(WidgetTester tester) {
  final dock = tester.widget<LoggerDock>(find.byType(LoggerDock));
  return (dock.logged, dock.total);
}

/// Weight and reps of the read-only rows, in the order shown.
List<(double, int)> _rows(WidgetTester tester) => [
  for (final row in tester.widgetList<LoggerSetRow>(find.byType(LoggerSetRow)))
    (row.kgs, row.reps),
];

/// Taps the row of set [n] of the exercise shown first.
Future<void> _selectRow(WidgetTester tester, int n) async {
  await tester.tap(find.byType(LoggerSetRow).at(n - 1));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'the last Log set leaves Save log in the dock, and it saves every '
    'set',
    (tester) async {
      var now = DateTime(2026, 12, 25);
      final logCubit = await _pumpNewLog(
        tester,
        _legs(),
        const Size(400, 800),
        now: () => now,
      );

      // Save is in the app bar until every set is logged.
      expect(find.text('Squat · set 1 of 2'), findsOneWidget);
      expect(_progress(tester), (0, 2));
      expect(find.text('Remove set 1'), findsOneWidget);
      expect(find.text('Log set 1'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Save log'), findsNothing);

      // Set 1 goes to 62.5 and set 2 follows; set 1 is logged.
      await tester.enterText(_dockFields(tester)[0], '62,5');
      await tester.pump();
      await tester.tap(find.text('Log set 1'));
      await tester.pumpAndSettle();
      expect(_rows(tester), [(62.5, 5), (62.5, 5)]);
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.text('Log set 2'), findsOneWidget);

      // The last Log set does not save: the dock offers Save log. (The lock
      // on Save log has not run out.)
      now = now.add(const Duration(seconds: 1));
      await tester.tap(find.text('Log set 2'));
      await tester.pump();
      expect(find.text('All 2 sets logged'), findsOneWidget);
      expect(find.text('Log set 2'), findsNothing);
      expect(find.text('Save'), findsNothing);
      expect(logCubit.savedLogs, isNull);

      // A double tap lands on the pixels of Log set: the first moments are
      // ignored.
      await tester.tap(find.text('Save log'));
      await tester.pump();
      expect(logCubit.savedLogs, isNull);

      now = now.add(const Duration(milliseconds: 600));
      await tester.tap(find.text('Save log'));
      await tester.pump();
      expect(logCubit.savedLogs!.single.sets.map((s) => (s.kgs, s.reps)), [
        (62.5, 5),
        (62.5, 5),
      ]);
    },
  );

  testWidgets('Save in the app bar keeps sets that were never logged', (
    tester,
  ) async {
    final logCubit = await _pumpNewLog(tester, _legs(), const Size(400, 800));

    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(logCubit.savedLogs!.single.sets, hasLength(2));
  });

  testWidgets('a logged set can be selected and marked as not logged', (
    tester,
  ) async {
    await _pumpNewLog(tester, _legs(), const Size(400, 800));

    await tester.tap(find.text('Log set 1'));
    await tester.pumpAndSettle();
    await _selectRow(tester, 1);
    expect(find.text('Update set 1'), findsOneWidget);
    await tester.tap(find.text('Mark as not logged'));
    await tester.pumpAndSettle();

    expect(_progress(tester), (0, 2));
    expect(find.text('Remove set 1'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.text('Log set 1'), findsOneWidget);
  });

  testWidgets('Log set does not confirm a set with an invalid value', (
    tester,
  ) async {
    await _pumpNewLog(tester, _legs(), const Size(400, 800));

    await tester.enterText(_dockFields(tester)[0], '');
    await tester.tap(find.text('Log set 1'));
    await tester.pumpAndSettle();

    expect(_progress(tester), (0, 2));
    expect(find.text('Log set 1'), findsOneWidget);
    expect(find.text('Enter a valid number'), findsWidgets);
  });

  testWidgets('weight and reps change by +/- and keep their prefilled values', (
    tester,
  ) async {
    final logCubit = await _pumpNewLog(
      tester,
      _legs(plannedSets: 1),
      const Size(400, 800),
      log: FakeLogCubit(
        LogInitial(),
        latestSetsByExerciseName: {
          1: [Set(exerciseId: 1, reps: 8, kgs: 62.5)],
        },
      ),
    );

    await tester.tap(_dockIncrease().first);
    await tester.pump();
    await tester.tap(find.text('Log set 1'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Save log'));
    await tester.pump();

    final set = logCubit.savedLogs!.single.sets.single;
    expect(set.kgs, 63.5);
    expect(set.reps, 8);
  });

  testWidgets('a change carries to later untouched sets, never to logged or '
      'hand-edited ones', (tester) async {
    final logCubit = await _pumpNewLog(
      tester,
      _legs(plannedSets: 4),
      const Size(400, 900),
    );
    List<double> weights() => _rows(tester).map((r) => r.$1).toList();
    List<int> reps() => _rows(tester).map((r) => r.$2).toList();

    // Sets 1 and 2 are logged at their prefilled 20 kg.
    for (var n = 1; n <= 2; n++) {
      await tester.tap(find.text('Log set $n'));
      await tester.pumpAndSettle();
    }
    // Set 4 is typed by hand.
    await _selectRow(tester, 4);
    await tester.enterText(_dockFields(tester)[0], '30');
    await tester.pump();
    // Set 1 goes to 62.5: a comma is read as the decimal point.
    await _selectRow(tester, 1);
    await tester.enterText(_dockFields(tester)[0], '62,5');
    await tester.pump();
    expect(weights(), [62.5, 20, 62.5, 30]);

    // Reps have +/- too (weight, then reps), and carry the same way.
    await _selectRow(tester, 3);
    await tester.tap(_dockIncrease().at(1));
    await tester.pump();
    expect(reps(), [5, 5, 6, 6]);

    // Log the rest.
    for (var n = 3; n <= 4; n++) {
      await tester.tap(find.text('Log set $n'));
      await tester.pumpAndSettle();
    }
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Save log'));
    await tester.pump();
    final sets = logCubit.savedLogs!.single.sets;
    expect(sets.map((s) => s.kgs), [62.5, 20, 62.5, 30]);
    expect(sets.map((s) => s.reps), [5, 5, 6, 6]);
  });

  testWidgets('a number that is not valid carries nowhere and blocks saving', (
    tester,
  ) async {
    final logCubit = await _pumpNewLog(
      tester,
      _legs(plannedSets: 2),
      const Size(400, 800),
    );

    await tester.enterText(_dockFields(tester)[0], '');
    await tester.pump();
    expect(_rows(tester), [(20, 5), (20, 5)]);

    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(logCubit.savedLogs, isNull);
    expect(find.text('Enter a valid number'), findsWidgets);
  });

  testWidgets('an exercise added during the log joins with its last values', (
    tester,
  ) async {
    final logCubit = await _pumpNewLog(
      tester,
      _legs(),
      const Size(400, 800),
      log: FakeLogCubit(
        LogInitial(),
        latestSetsByExerciseName: {
          6: [
            Set(exerciseId: 40, reps: 15, kgs: 20),
            Set(exerciseId: 40, reps: 12, kgs: 22.5),
          ],
        },
        recentExercises: [
          RecentExercise(
            exerciseNameId: 6,
            name: 'Face pull',
            lastReps: 12,
            lastKgs: 22.5,
            lastDate: DateTime(2026, 12, 22),
          ),
        ],
      ),
    );

    await tester.tap(find.text('Add exercise'));
    await tester.pumpAndSettle();
    expect(find.text('Recent'), findsOneWidget);
    await tester.tap(find.text('Last time 22.5 kg × 12 reps · Dec 22, 2026'));
    await tester.pumpAndSettle();

    expect(find.text('Face pull'), findsOneWidget);
    expect(_progress(tester), (0, 5));
    expect(find.text('Remove set 1'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pump();
    final added = logCubit.savedLogs!.single.sets.where(
      (set) => set.exerciseId == -6,
    );
    // Three sets, the last known values repeated for the third.
    expect(added.map((set) => (set.reps, set.kgs)), [
      (15, 20.0),
      (12, 22.5),
      (12, 22.5),
    ]);
  });

  testWidgets('an exercise without history starts from the form defaults', (
    tester,
  ) async {
    final logCubit = await _pumpNewLog(tester, _legs(), const Size(400, 800));

    await tester.tap(find.text('Add exercise'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dips'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();

    final added = logCubit.savedLogs!.single.sets.where(
      (set) => set.exerciseId == -5,
    );
    expect(added.map((set) => (set.reps, set.kgs)), [
      (1, 5.0),
      (1, 5.0),
      (1, 5.0),
    ]);
  });

  testWidgets('editing a log names an exercise that was added to it', (
    tester,
  ) async {
    final logCubit = FakeLogCubit(LogInitial(), exerciseNames: {9: 'Dips'});
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<LoggerCubit>.value(
            value: FakeLoggerCubit(
              ChosenTraining(
                training: Training(id: 1, title: 'Legs', exercises: []),
              ),
            ),
          ),
          BlocProvider<LogCubit>.value(value: logCubit),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LoggerDetails(
            logToEdit: Log(
              id: 1,
              trainingId: 1,
              sets: [Set(exerciseId: 9, reps: 8, kgs: 0)],
              createdAt: DateTime(2026),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dips'), findsOneWidget);
    expect(find.text('Unknown exercise'), findsNothing);
    // A saved log is already logged: the dock only offers Save log.
    expect(find.text('All 1 sets logged'), findsOneWidget);
    expect(find.text('Save log'), findsOneWidget);
    expect(find.text('Save'), findsNothing);
  });

  testWidgets('saving a long workout keeps the sets that are off screen', (
    tester,
  ) async {
    final logCubit = await _pumpNewLog(
      tester,
      Training(
        id: 1,
        title: 'Full body',
        exercises: [
          for (var id = 1; id <= 8; id++)
            Exercise(
              id: id,
              exerciseNameId: id,
              exerciseName: 'Exercise $id',
              reps: 5,
              kgs: 20,
              plannedSets: 3,
            ),
        ],
      ),
      const Size(400, 600),
    );

    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(logCubit.savedLogs!.single.sets, hasLength(24));
  });

  testWidgets('a set added after a removal saves the values it shows', (
    tester,
  ) async {
    final logCubit = await _pumpNewLog(
      tester,
      Training(
        id: 1,
        title: 'Legs',
        exercises: [
          Exercise(
            id: 1,
            exerciseNameId: 1,
            exerciseName: 'Squat',
            reps: 5,
            kgs: 20,
            plannedSets: 2,
          ),
        ],
      ),
      const Size(320, 700),
    );

    // The weight used to be squeezed out of view on narrow phones.
    expect(tester.getSize(_dockFields(tester)[0]).width, greaterThan(110));

    await _selectRow(tester, 2);
    await tester.enterText(_dockFields(tester)[0], '70');
    await tester.pump();
    expect(_rows(tester), [(20, 5), (70, 5)]);
    await tester.tap(find.text('Remove set 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Set'));
    await tester.pumpAndSettle();
    expect(_rows(tester), [(20, 5), (20, 5)]);

    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(logCubit.savedLogs!.single.sets.map((set) => set.kgs), [20, 20]);
  });

  testWidgets('LoggerDetails uses latest exercise sets and planned counts', (
    WidgetTester tester,
  ) async {
    // Setup Data
    final exercise1 = Exercise(
      id: 1,
      exerciseNameId: 1,
      exerciseName: 'Squat',
      reps: 5,
      kgs: 20.0,
      plannedSets: 2,
    );
    final exercise2 = Exercise(
      id: 2,
      exerciseNameId: 2,
      exerciseName: 'Lunge',
      reps: 10,
      kgs: 10.0,
      plannedSets: 1,
    );

    final training = Training(
      id: 1,
      title: 'Legs',
      exercises: [exercise1, exercise2],
    );

    // Reuse the most recent logged sets for the same exercise names.
    final latestSets = {
      1: [
        Set(exerciseId: 1, reps: 8, kgs: 100.0),
        Set(exerciseId: 1, reps: 6, kgs: 90.0),
      ],
    };

    // Setup Cubits
    final loggerCubit = FakeLoggerCubit(ChosenTraining(training: training));
    final logCubit = FakeLogCubit(
      LogInitial(),
      latestSetsByExerciseName: latestSets,
    );

    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<LoggerCubit>.value(value: loggerCubit),
          BlocProvider<LogCubit>.value(value: logCubit),
        ],
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          home: LoggerDetails(),
        ),
      ),
    );

    // Initial pump
    await tester.pump();

    // Settle to let async init complete
    await tester.pumpAndSettle();

    // Verify Exercise 1 (Squat) uses values from Last Log (8 reps, 100 kgs)
    expect(find.text('Squat'), findsOneWidget);
    expect(find.text('Lunge'), findsOneWidget);

    // Planned set counts are respected and prior values are reused by set order.
    expect(find.byType(Card), findsNWidgets(2));
    expect(_rows(tester), [(100, 8), (90, 6), (10, 10)]);
    // The dock starts on the first set.
    expect(find.text('Squat · set 1 of 2'), findsOneWidget);
    expect(find.text('Log set 1'), findsOneWidget);

    // The date is below the sets, not the first field, and the page has no
    // bottom bar.
    expect(
      tester.getTopLeft(find.text('Date')).dy,
      greaterThan(tester.getBottomLeft(find.byType(LoggerSetRow).last).dy),
    );
    expect(find.byType(NavigationBar), findsNothing);

    // The dock rides above the keyboard, its button 56 dp tall.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(LoggerDock)).bottom,
      lessThanOrEqualTo(500),
    );
    final button = tester.getRect(
      find.widgetWithText(FilledButton, 'Log set 1'),
    );
    expect(button.height, 56);
    expect(button.bottom, lessThanOrEqualTo(500 - 12));
  });

  testWidgets('editing a log keeps sets of an exercise no longer in training', (
    tester,
  ) async {
    final logCubit = FakeLogCubit(LogInitial());
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<LoggerCubit>.value(
            value: FakeLoggerCubit(
              ChosenTraining(
                training: Training(id: 1, title: 'Legs', exercises: []),
              ),
            ),
          ),
          BlocProvider<LogCubit>.value(value: logCubit),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LoggerDetails(
            logToEdit: Log(
              id: 1,
              trainingId: 1,
              sets: [Set(exerciseId: 9, reps: 8, kgs: 40)],
              createdAt: DateTime(2026),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Unknown exercise'), findsOneWidget);
    await tester.tap(find.text('+ Set'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(logCubit.savedLogs!.single.sets, [
      Set(exerciseId: 9, reps: 8, kgs: 40),
      Set(exerciseId: 9, reps: 8, kgs: 40),
    ]);
  });

  testWidgets('saving with an empty weight is blocked and shows an error', (
    tester,
  ) async {
    final logCubit = await _pumpNewLog(
      tester,
      _legs(plannedSets: 1),
      const Size(400, 700),
    );

    await tester.enterText(_dockFields(tester)[0], '');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(logCubit.savedLogs, isNull);
    expect(find.text('Enter a valid number'), findsWidgets);
  });

  testWidgets('LoggerDetails shows loading when training is mismatched', (
    WidgetTester tester,
  ) async {
    // Setup Data

    // Log for Training 1
    final log = Log(id: 1, trainingId: 1, sets: [], createdAt: DateTime.now());

    // LoggerCubit has Training 2 (Mismatched)
    final mismatchedTraining = Training(id: 2, title: 'Chest', exercises: []);
    final loggerCubit = FakeLoggerCubit(
      ChosenTraining(training: mismatchedTraining),
    );

    // LogCubit returns null for latest log (new log scenario)
    final logCubit = FakeLogCubit(LogInitial());

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<LoggerCubit>.value(value: loggerCubit),
          BlocProvider<LogCubit>.value(value: logCubit),
        ],
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          home: LoggerDetails(logToEdit: log),
        ),
      ),
    );

    // Should show loading because training ID (2) != log training ID (1)
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Even after settling (if we don't update the cubit), it should stay loading or empty
    // In a real app, loadTraining would be called and eventually update the state.
    // Here we just verify the guard works.
  });

  group('set-logged beat', () {
    const caption = 'Also set 2–3 → 62.5 kg';

    testWidgets('the caption names what the carry changed, for 2.5 s, and '
        'a live region says it', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpNewLog(tester, _legs(plannedSets: 3), const Size(400, 900));
      await tester.enterText(_dockFields(tester)[0], '62,5');
      await tester.pump();

      await tester.tap(find.text('Log set 1'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text(caption), findsOneWidget);
      // Hidden from screen readers; the announcement says it instead.
      expect(find.bySemanticsLabel(caption), findsNothing);
      expect(
        find.bySemanticsLabel(
          'Set 1 logged, 62.5 kilograms, 5 reps. '
          'Also set 2 to 3 now 62.5 kg. '
          'Next: Squat, set 2, 62.5 kilograms, 5 reps.',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('1 of 3 sets logged'), findsOneWidget);

      // Still there just before 2.5 s, gone once it has faded out.
      await tester.pump(const Duration(milliseconds: 2200));
      expect(find.text(caption), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text(caption), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text(caption), findsNothing);
      semantics.dispose();
    });

    testWidgets('only the rows the carry changed flash, and nothing is '
        'shown when it changed nothing', (tester) async {
      await _pumpNewLog(tester, _legs(plannedSets: 3), const Size(400, 900));
      List<int> pulses() => [
        for (final row in tester.widgetList<LoggerSetRow>(
          find.byType(LoggerSetRow),
        ))
          row.carryPulse,
      ];

      // Nothing was edited: nothing to say, no flash.
      await tester.tap(find.text('Log set 1'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Also set'), findsNothing);
      expect(pulses(), [0, 0, 0]);

      // Set 2 goes to 62.5 and set 3 follows; set 1 is not touched.
      await tester.enterText(_dockFields(tester)[0], '62,5');
      await tester.pump();
      await tester.tap(find.text('Log set 2'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Also set 3 → 62.5 kg'), findsOneWidget);
      expect(pulses(), [0, 0, 1]);

      // Selecting another set takes the caption away.
      await _selectRow(tester, 1);
      expect(find.textContaining('Also set'), findsNothing);
    });

    testWidgets('the progress line has one segment per set', (tester) async {
      await _pumpNewLog(tester, _legs(plannedSets: 3), const Size(400, 900));
      await tester.tap(find.text('Log set 1'));
      await tester.pump(const Duration(milliseconds: 300));
      final dock = tester.widget<LoggerDock>(find.byType(LoggerDock));
      expect(dock.segments, [
        [true, false, false],
      ]);
      // The dock no longer carries a text counter.
      expect(find.text('1 of 3 sets logged'), findsNothing);
    });
  });

  testWidgets('Remove set and its Undo keep the values and the logged sets', (
    tester,
  ) async {
    await _pumpNewLog(tester, _legs(plannedSets: 3), const Size(400, 800));

    // Set 2 -> 30 kg and set 3 -> 40 kg, by hand.
    await _selectRow(tester, 2);
    await tester.enterText(_dockFields(tester)[0], '30');
    await tester.pump();
    await _selectRow(tester, 3);
    await tester.enterText(_dockFields(tester)[0], '40');
    await tester.pump();
    expect(_rows(tester), [(20, 5), (30, 5), (40, 5)]);

    // Sets 3 and 1 are logged. A logged set offers Mark as not logged, never
    // Remove; set 2 does offer Remove.
    await tester.tap(find.text('Log set 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log set 1'));
    await tester.pumpAndSettle();
    await _selectRow(tester, 1);
    expect(find.text('Mark as not logged'), findsOneWidget);
    expect(find.text('Remove set 1'), findsNothing);
    await _selectRow(tester, 2);
    final dockHeight = tester.getSize(find.byType(LoggerDock)).height;
    await tester.tap(find.text('Remove set 2'));
    await tester.pumpAndSettle();

    // Set 3 (logged) is set 2 now.
    expect(_rows(tester), [(20, 5), (40, 5)]);
    expect(find.text('Set 2 removed from Squat'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(LoggerSetRow),
        matching: find.byIcon(Icons.check),
      ),
      findsNWidgets(2),
    );
    // The snackbar sits above the dock, not over Log set.
    final snackBottom = tester
        .getBottomLeft(find.text('Set 2 removed from Squat'))
        .dy;
    expect(
      snackBottom,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(LoggerDock)).dy),
    );

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(_rows(tester), [(20, 5), (30, 5), (40, 5)]);
    // Sets 1 and 3 are logged, at their places; set 2 is not.
    expect(
      find.descendant(
        of: find.byType(LoggerSetRow),
        matching: find.byIcon(Icons.check),
      ),
      findsNWidgets(2),
    );
    expect(find.text('Log set 2'), findsOneWidget);
    expect(find.text('Remove set 2'), findsOneWidget);
    expect(tester.getSize(find.byType(LoggerDock)).height, dockHeight);
  });

  testWidgets('+ Set copies the last set, Undo takes it out while unlogged', (
    tester,
  ) async {
    await _pumpNewLog(tester, _legs(), const Size(400, 800));

    expect(find.bySemanticsLabel('Add set to Squat'), findsOneWidget);
    expect(tester.getSize(find.text('+ Set')).height, lessThan(48));
    expect(
      tester.getSize(find.widgetWithText(TextButton, '+ Set')).height,
      greaterThanOrEqualTo(48),
    );
    await _selectRow(tester, 2);
    await tester.enterText(_dockFields(tester)[0], '30');
    await tester.pump();
    await tester.tap(find.text('+ Set'));
    await tester.pumpAndSettle();

    expect(_rows(tester), [(20, 5), (30, 5), (30, 5)]);
    expect(find.text('Set 3 added to Squat'), findsOneWidget);
    // Not selected: the dock stays on set 2.
    expect(find.text('Squat · set 2 of 3'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(_rows(tester), [(20, 5), (30, 5)]);

    // Once the new set is logged there is nothing left to undo.
    await tester.tap(find.text('+ Set'));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
    for (final n in [2, 1, 3]) {
      await tester.tap(find.text('Log set $n'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Undo'), findsNothing);
    expect(_rows(tester), hasLength(3));
  });

  testWidgets('the Undo snackbar dismisses itself after 5 s', (tester) async {
    await _pumpNewLog(tester, _legs(), const Size(400, 800));

    await tester.tap(find.text('+ Set'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('+ Set after the last Log set puts the snackbar above the '
      'taller dock', (tester) async {
    await _pumpNewLog(tester, _legs(), const Size(400, 800));
    for (final n in [1, 2]) {
      await tester.tap(find.text('Log set $n'));
      await tester.pumpAndSettle();
    }
    // Every set is logged: the dock is Save log, with no steppers.
    expect(find.text('Save log'), findsOneWidget);
    final shortDock = tester.getSize(find.byType(LoggerDock)).height;

    await tester.tap(find.text('+ Set'));
    await tester.pumpAndSettle();

    // The new set is not logged: the dock is Log set 3 again, and taller.
    expect(find.text('Log set 3'), findsOneWidget);
    expect(
      tester.getSize(find.byType(LoggerDock)).height,
      greaterThan(shortDock),
    );
    expect(find.text('Set 3 added to Squat'), findsOneWidget);
    final dockTop = tester.getTopLeft(find.byType(LoggerDock)).dy;
    expect(
      tester.getBottomLeft(find.text('Set 3 added to Squat')).dy,
      lessThanOrEqualTo(dockTop),
    );
  });

  testWidgets('removing a set that carried values leaves no stale caption', (
    tester,
  ) async {
    await _pumpNewLog(tester, _legs(plannedSets: 3), const Size(400, 800));

    // Set 1 goes to 62.5 and the carry writes it to sets 2 and 3.
    await tester.enterText(_dockFields(tester)[0], '62.5');
    await tester.pump();
    expect(_rows(tester), [(62.5, 5), (62.5, 5), (62.5, 5)]);

    // Set 1 is taken out: the old set 2 is the first now. Logging it carries
    // nothing, so nothing is said and no row flashes.
    await tester.tap(find.text('Remove set 1'));
    await tester.pumpAndSettle();
    expect(_rows(tester), [(62.5, 5), (62.5, 5)]);
    await tester.tap(find.text('Log set 1'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('Also set'), findsNothing);
    expect([
      for (final row in tester.widgetList<LoggerSetRow>(
        find.byType(LoggerSetRow),
      ))
        row.carryPulse,
    ], everyElement(0));
  });

  testWidgets('a refused value shows a pill and the dock keeps its height', (
    tester,
  ) async {
    await _pumpNewLog(tester, _legs(), const Size(400, 800));
    final height = tester.getSize(find.byType(LoggerDock)).height;
    // The pill is the only place the sentence is shown.
    Finder pill() => find.byWidgetPredicate(
      (w) =>
          w is Text &&
          w.data == 'Enter a valid number' &&
          w.style?.color == appTheme.colorScheme.onErrorContainer,
    );

    await tester.enterText(_dockFields(tester)[0], '');
    await tester.tap(find.text('Log set 1'));
    await tester.pumpAndSettle();

    expect(pill(), findsOneWidget);
    expect(find.text('Remove set 1'), findsNothing);
    expect(tester.getSize(find.byType(LoggerDock)).height, height);

    // A valid value takes the pill away.
    await tester.enterText(_dockFields(tester)[0], '22');
    // The pill fades out over 150 ms (the frame that starts it comes first).
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 200));
    expect(pill(), findsNothing);
    expect(find.text('Remove set 1'), findsOneWidget);
  });

  testWidgets('dock numerals are 24 and shrink only when they do not fit', (
    tester,
  ) async {
    Training withKgs(double kgs) => Training(
      id: 1,
      title: 'Legs',
      exercises: [
        Exercise(
          id: 1,
          exerciseNameId: 1,
          exerciseName: 'Squat',
          reps: 5,
          kgs: kgs,
          plannedSets: 2,
        ),
      ],
    );
    // The test font is as wide as it is tall, so a short value stands in.
    double size(WidgetTester tester) =>
        tester.widget<TextField>(_dockFields(tester)[0]).style!.fontSize!;

    await _pumpNewLog(tester, withKgs(5), const Size(360, 700));
    expect(size(tester), 24);
    expect(
      tester.widget<TextField>(_dockFields(tester)[0]).style!.fontWeight,
      FontWeight.w700,
    );

    await tester.pumpWidget(const SizedBox());
    await _pumpNewLog(tester, withKgs(1000.5), const Size(320, 700));
    expect(size(tester), lessThan(24));
  });

  testWidgets('weights show the locale decimal separator', (tester) async {
    final training = Training(
      id: 1,
      title: 'Legs',
      exercises: [
        Exercise(
          id: 1,
          exerciseNameId: 1,
          exerciseName: 'Squat',
          reps: 5,
          kgs: 72.5,
          plannedSets: 2,
        ),
      ],
    );
    await _pumpNewLog(
      tester,
      training,
      const Size(400, 800),
      locale: const Locale('it'),
    );

    // Rows and dock; typing either separator is read the same.
    expect(find.textContaining('72,5'), findsNWidgets(3));
    expect(find.text('72.5'), findsNothing);
    await tester.enterText(_dockFields(tester)[0], '62.5');
    await tester.pump();
    expect(_rows(tester), [(62.5, 5), (62.5, 5)]);
    expect(find.textContaining('62,5'), findsNWidgets(3));
  });
}
