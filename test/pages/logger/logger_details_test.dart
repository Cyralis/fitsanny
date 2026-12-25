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
}) async {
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
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: LoggerDetails()),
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

/// Weight and reps fields of the set rows, row by row.
List<TextField> _setFields(WidgetTester tester) => tester
    .widgetList<TextField>(
      find.descendant(
        of: find.byType(LoggerSetRow),
        matching: find.byType(TextField),
      ),
    )
    .toList();

void main() {
  testWidgets('Log set confirms one set at a time and Save keeps them all', (
    tester,
  ) async {
    final logCubit = await _pumpNewLog(tester, _legs(), const Size(400, 800));

    expect(find.text('0 of 2 sets logged'), findsOneWidget);
    expect(find.text('Log set'), findsOneWidget);

    await tester.tap(find.text('Log set'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 sets logged'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tap(find.text('Log set'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 2 sets logged'), findsOneWidget);
    // Nothing left to log: Save is the one button, and the last Log set
    // tap has already saved the log.
    expect(find.text('Log set'), findsNothing);
    expect(logCubit.savedLogs!.single.sets, hasLength(2));
  });

  testWidgets('Save keeps sets that were never logged', (tester) async {
    final logCubit = await _pumpNewLog(tester, _legs(), const Size(400, 800));

    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(logCubit.savedLogs!.single.sets, hasLength(2));
  });

  testWidgets('a logged set can be marked as not logged', (tester) async {
    await _pumpNewLog(tester, _legs(), const Size(400, 800));

    await tester.tap(find.text('Log set'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mark as not logged'));
    await tester.pumpAndSettle();

    expect(find.text('0 of 2 sets logged'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNothing);
  });

  testWidgets('Log set does not confirm a set with an invalid value', (
    tester,
  ) async {
    await _pumpNewLog(tester, _legs(), const Size(400, 800));
    final weights = find.byWidgetPredicate(
      (widget) => widget is TextField && widget.controller?.text == '20',
    );

    await tester.enterText(weights.first, '');
    await tester.tap(find.text('Log set'));
    await tester.pumpAndSettle();

    expect(find.text('0 of 2 sets logged'), findsOneWidget);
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

    await tester.tap(find.byTooltip('Increase').first);
    await tester.pump();
    await tester.tap(find.text('Log set'));
    await tester.pumpAndSettle();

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
    List<String> weights() => [
      for (var i = 0; i < 8; i += 2) _setFields(tester)[i].controller!.text,
    ];
    List<String> reps() => [
      for (var i = 1; i < 8; i += 2) _setFields(tester)[i].controller!.text,
    ];

    // Sets 1 and 2 are logged at their prefilled 20 kg.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Log set'));
      await tester.pumpAndSettle();
    }
    // Set 4 is typed by hand.
    await tester.enterText(find.byWidget(_setFields(tester)[6]), '30');
    await tester.pump();
    // Set 1 goes to 62.5: a comma is read as the decimal point.
    await tester.enterText(find.byWidget(_setFields(tester)[0]), '62,5');
    await tester.pump();
    expect(weights(), ['62.5', '20', '62.5', '30']);

    // Reps have +/- too (weight and reps buttons alternate), and carry the
    // same way.
    await tester.tap(find.byTooltip('Increase').at(5)); // reps of set 3
    await tester.pump();
    expect(reps(), ['5', '5', '6', '6']);

    // Log the rest: the last tap saves.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Log set'));
      await tester.pumpAndSettle();
    }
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

    await tester.enterText(find.byWidget(_setFields(tester)[0]), '');
    await tester.pump();
    expect(_setFields(tester)[2].controller!.text, '20');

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
    expect(find.text('0 of 5 sets logged'), findsOneWidget);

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
          home: Scaffold(
            body: LoggerDetails(
              logToEdit: Log(
                id: 1,
                trainingId: 1,
                sets: [Set(exerciseId: 9, reps: 8, kgs: 0)],
                createdAt: DateTime(2026),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dips'), findsOneWidget);
    expect(find.text('Unknown exercise'), findsNothing);
    // A saved log is already logged.
    expect(find.text('1 of 1 sets logged'), findsOneWidget);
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
    Finder weights() => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.controller?.text == '20',
    );

    // The weight used to be squeezed out of view on narrow phones.
    expect(tester.getSize(weights().first).width, greaterThan(110));

    await tester.enterText(weights().last, '70');
    await tester.tap(find.text('Remove set'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add set'));
    await tester.pumpAndSettle();
    expect(weights(), findsNWidgets(2));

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
          home: Scaffold(body: LoggerDetails()),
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
    expect(find.text('1'), findsNWidgets(2));
    expect(find.text('2'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is TextField && widget.controller?.text == '100',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is TextField && widget.controller?.text == '90',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is TextField && widget.controller?.text == '10',
      ),
      findsNWidgets(2), // 10 kg and 10 reps
    );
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
          home: Scaffold(
            body: LoggerDetails(
              logToEdit: Log(
                id: 1,
                trainingId: 1,
                sets: [Set(exerciseId: 9, reps: 8, kgs: 40)],
                createdAt: DateTime(2026),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Unknown exercise'), findsOneWidget);
    await tester.tap(find.text('Add set'));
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
            plannedSets: 1,
          ),
        ],
      ),
      const Size(400, 700),
    );
    final weight = find.byWidgetPredicate(
      (widget) => widget is TextField && widget.controller?.text == '20',
    );

    await tester.enterText(weight, '');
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
          home: Scaffold(body: LoggerDetails(logToEdit: log)),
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
}
