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
import 'package:fitsanny/pages/logger/logger_details.dart';
import 'package:fitsanny/pages/logger/logger_home.dart';
import 'package:fitsanny/pages/logger/logger_shell_router.dart';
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
      ('Training', TrainingHome),
      ('Log', LoggerHome),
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

  testWidgets('the bar has five items with Start log in the centre and no '
      'Goals', (tester) async {
    await pumpApp(tester);
    final bar = find.byType(NavigationBar);
    final items = find.descendant(
      of: bar,
      matching: find.byWidgetPredicate(
        (w) => w is NavigationDestination || w is IconButton,
      ),
    );
    expect(items, findsNWidgets(5));
    expect(
      find.descendant(of: bar, matching: find.byType(NavigationDestination)),
      findsNWidgets(4),
    );
    final start = find.descendant(
      of: bar,
      matching: find.byTooltip('Start log'),
    );
    expect(start, findsOneWidget);
    expect(
      tester.getSize(
        find.descendant(of: bar, matching: find.byType(IconButton)),
      ),
      const Size(64, 64),
    );
    expect(tester.getCenter(start).dx, tester.getCenter(bar).dx);

    final labels = tester
        .widgetList<NavigationDestination>(
          find.descendant(
            of: bar,
            matching: find.byType(NavigationDestination),
          ),
        )
        .map((d) => d.label);
    expect(labels, ['Home', 'Calendar', 'Training', 'Log']);
    expect(tab('Goals'), findsNothing);
  }, variant: platforms);

  testWidgets('Start log opens the log start flow from other tabs', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byType(TrainingHome), findsOneWidget);
    await tester.tap(find.byTooltip('Start log'));
    await tester.pumpAndSettle();
    expect(find.byType(LoggerHome), findsOneWidget);
    expect(find.byType(TrainingHome), findsNothing);
    expect(find.byType(TrainingSearchAnchor), findsOneWidget);

    // It also works while already on the Log tab.
    await tester.tap(find.byTooltip('Start log'));
    await tester.pumpAndSettle();
    expect(find.byType(LoggerHome), findsOneWidget);

    // A log in progress is a full-screen page: no bottom bar, and back
    // returns to where it was opened from.
    router.push('/log/new');
    // The page waits for a training here, so a spinner never settles.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoggerDetails), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(LoggerHome), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  }, variant: platforms);

  testWidgets('the Goals route still works without a tab', (tester) async {
    await pumpApp(tester);
    router.go('/goals');
    await tester.pumpAndSettle();
    expect(find.byType(GoalsPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.byTooltip('Start log'));
    await tester.pumpAndSettle();
    expect(find.byType(LoggerHome), findsOneWidget);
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
