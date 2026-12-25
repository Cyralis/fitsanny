import 'package:fitsanny/bloc/log/log_cubit.dart';
import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/model/log.dart';
import 'package:fitsanny/model/set.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/logger/logger_cubit.dart';
import 'package:fitsanny/pages/logger/logger_details.dart';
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
  List<Log>? savedLogs;

  FakeLogCubit(super.state, {this.latestSetsByExerciseName = const {}});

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

Future<FakeLogCubit> _pumpNewLog(
  WidgetTester tester,
  Training training,
  Size size,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final logCubit = FakeLogCubit(LogInitial());
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<LoggerCubit>.value(
          value: FakeLoggerCubit(ChosenTraining(training: training)),
        ),
        BlocProvider<LogCubit>.value(value: logCubit),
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

void main() {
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
