import 'package:fitsanny/bloc/log/log_cubit.dart';
import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/model/log.dart';
import 'package:fitsanny/model/set.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/logger/logger_cubit.dart';
import 'package:fitsanny/pages/logger/logger_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:fitsanny/l10n/app_localizations.dart';

// Fake Cubits
class FakeLoggerCubit extends Cubit<LoggerState> implements LoggerCubit {
  FakeLoggerCubit(LoggerState state) : super(state);

  @override
  void chooseTraining(Training training) {}

  @override
  Future<void> loadTraining(int trainingId) async {}

  @override
  void clearTraining() {}
}

class FakeLogCubit extends Cubit<LogState> implements LogCubit {
  final Map<int, List<Set>> latestSetsByExerciseName;

  FakeLogCubit(LogState state, {this.latestSetsByExerciseName = const {}})
    : super(state);

  @override
  Future<void> addLogs(
    List<Log> logs, {
    Function(bool, {dynamic data})? onComplete,
  }) async {}

  @override
  Future<void> updateLog(
    Log log, {
    Function(bool, {dynamic data})? onComplete,
  }) async {}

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

void main() {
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
    expect(find.text('Set #1'), findsNWidgets(2));
    expect(find.text('Set #2'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is TextField && widget.controller?.text == '100.0',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is TextField && widget.controller?.text == '90.0',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is TextField && widget.controller?.text == '10.0',
      ),
      findsOneWidget,
    );
  });

  testWidgets('LoggerDetails shows loading when training is mismatched', (
    WidgetTester tester,
  ) async {
    // Setup Data
    final training = Training(id: 1, title: 'Legs', exercises: []);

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
