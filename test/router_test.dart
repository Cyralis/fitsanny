import 'package:bloc_test/bloc_test.dart';
import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_state.dart';
import 'package:fitsanny/bloc/log/log_cubit.dart';
import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/goals/goals_page.dart';
import 'package:fitsanny/pages/logger/logger_cubit.dart';
import 'package:fitsanny/pages/logger/logger_home.dart';
import 'package:fitsanny/pages/training/training_form.dart';
import 'package:fitsanny/pages/training/training_home.dart';
import 'package:fitsanny/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _TrainingCubit extends Cubit<TrainingState> implements TrainingCubit {
  _TrainingCubit() : super(TrainingsInitial());

  @override
  Future<void> loadTrainings() async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    emit(
      TrainingsLoaded([
        Training(id: 1, title: 'Push day', description: '', exercises: []),
      ]),
    );
  }

  @override
  void startNewTraining(Training training) =>
      emit(NewTraining(training: training));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LogCubit extends MockCubit<LogState> implements LogCubit {}

class _LoggerCubit extends MockCubit<LoggerState> implements LoggerCubit {}

class _GoalCubit extends MockCubit<GoalState> implements GoalCubit {}

class _ExerciseNameCubit extends MockCubit<ExerciseNamesState>
    implements ExerciseNameCubit {}

void main() {
  setUpAll(() => registerFallbackValue(DateTime(2026)));

  Future<void> pumpApp(WidgetTester tester) async {
    final training = _TrainingCubit();
    addTearDown(training.close);
    final log = _LogCubit();
    when(() => log.state).thenReturn(const LogsLoaded([]));
    when(() => log.loadLogsTimeSpan(any(), any())).thenAnswer((_) async {});
    final logger = _LoggerCubit();
    when(() => logger.state).thenReturn(const LoggerState(training: null));
    final goal = _GoalCubit();
    when(() => goal.state).thenReturn(const GoalsLoaded([]));
    when(() => goal.loadGoals()).thenAnswer((_) async {});
    final names = _ExerciseNameCubit();
    when(() => names.state).thenReturn(const ExerciseNamesLoaded([]));
    when(() => names.loadExerciseNames()).thenAnswer((_) async {});

    router.go('/training');
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<TrainingCubit>.value(value: training),
          BlocProvider<LogCubit>.value(value: log),
          BlocProvider<LoggerCubit>.value(value: logger),
          BlocProvider<GoalCubit>.value(value: goal),
          BlocProvider<ExerciseNameCubit>.value(value: names),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder tab(String label) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );

  // iOS and Android animate pages differently.
  final platforms = TargetPlatformVariant({
    TargetPlatform.iOS,
    TargetPlatform.android,
  });

  testWidgets('switching tabs never shows two pages at once', (tester) async {
    await pumpApp(tester);
    var previous = find.byType(TrainingHome);
    expect(previous, findsOneWidget);
    for (final (label, page) in [
      ('Log', LoggerHome),
      ('Goals', GoalsPage),
      ('Training', TrainingHome),
    ]) {
      await tester.tap(tab(label));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(page), findsOneWidget);
      expect(previous, findsNothing);
      previous = find.byType(page);
    }
    await tester.pumpAndSettle();
  }, variant: platforms);

  testWidgets('the training form stays open until another tab is tapped', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(TrainingForm), findsOneWidget);

    await tester.tap(tab('Log'));
    await tester.pumpAndSettle();
    expect(find.byType(LoggerHome), findsOneWidget);
  }, variant: platforms);
}
