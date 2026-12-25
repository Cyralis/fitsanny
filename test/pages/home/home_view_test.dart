import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/model/set.dart';
import 'package:fitsanny/model/since_last_time.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/home/charts/chart_data.dart';
import 'package:fitsanny/pages/home/home.dart';
import 'package:fitsanny/pages/home/home_cubit.dart';
import 'package:fitsanny/pages/home/home_state.dart';
import 'package:fitsanny/pages/logger/logger_cubit.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeHomeCubit extends Cubit<HomeState> implements HomeCubit {
  _FakeHomeCubit(super.state);

  @override
  Future<void> load() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Exercise _exercise(String name) =>
    Exercise(exerciseNameId: 1, exerciseName: name, reps: 8, kgs: 20);

final _push = Training(
  id: 1,
  title: 'Push day',
  exercises: [
    _exercise('Bench press'),
    _exercise('Overhead press'),
    _exercise('Incline dumbbell press'),
    _exercise('Dips'),
    _exercise('Triceps pushdown'),
  ],
);

const _sinceLast = SinceLastTime(
  trainingName: 'Pull day',
  date: null,
  volume: 4980,
  volumeDelta: 210,
  heaviestExerciseName: 'Barbell row',
  heaviestKgs: 70,
  heaviestReps: 8,
  heaviestDelta: 2.5,
);

ChartData _goal(
  String name, {
  required double kgs,
  required double target,
  double? before,
  GoalType type = GoalType.weight,
  int reps = 8,
  int? goalReps,
}) => ChartData(
  goal: Goal(exerciseId: 1, reps: goalReps ?? reps, kgs: target, type: type),
  latestSet: Set(exerciseId: 1, reps: reps, kgs: kgs),
  previousSet: before == null
      ? null
      : Set(exerciseId: 1, reps: reps, kgs: before),
  exerciseName: name,
);

void main() {
  late LoggerCubit loggerCubit;
  late List<String> visited;

  setUp(() {
    loggerCubit = LoggerCubit();
    visited = [];
  });

  tearDown(() => loggerCubit.close());

  Future<void> pumpHome(
    WidgetTester tester,
    HomeState state, {
    DateTime? now,
    Locale locale = const Locale('en'),
    double width = 390,
  }) async {
    tester.view.physicalSize = Size(width, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Widget stub(String path) => Scaffold(body: Text('page $path'));
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, _) => Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: BlocProvider<HomeCubit>.value(
                value: _FakeHomeCubit(state),
                child: HomeView(now: now ?? DateTime(2026, 12, 25, 9)),
              ),
            ),
          ),
        ),
        for (final path in ['/log', '/log/new', '/goals', '/training/new'])
          GoRoute(
            path: path,
            builder: (context, _) {
              visited.add(path);
              return stub(path);
            },
          ),
      ],
    );
    await tester.pumpWidget(
      BlocProvider<LoggerCubit>.value(
        value: loggerCubit,
        child: MaterialApp.router(
          theme: appTheme,
          routerConfig: router,
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en'), Locale('de'), Locale('it')],
        ),
      ),
    );
    // A spinner never settles.
    if (state is HomeLoading) {
      await tester.pump(const Duration(milliseconds: 50));
    } else {
      await tester.pumpAndSettle();
    }
  }

  testWidgets('greets Sanny by time of day', (tester) async {
    await pumpHome(tester, const HomeLoading(), now: DateTime(2026, 12, 25, 9));
    expect(find.text('Good morning, Sanny'), findsOneWidget);

    await pumpHome(
      tester,
      const HomeLoading(),
      now: DateTime(2026, 12, 25, 14),
    );
    expect(find.text('Good afternoon, Sanny'), findsOneWidget);

    await pumpHome(
      tester,
      const HomeLoading(),
      now: DateTime(2026, 12, 25, 21),
    );
    expect(find.text('Good evening, Sanny'), findsOneWidget);

    await pumpHome(tester, const HomeLoading(), now: DateTime(2026, 12, 25, 3));
    expect(find.text('Good evening, Sanny'), findsOneWidget);
  });

  testWidgets('shows a spinner while loading and the message on error', (
    tester,
  ) async {
    await pumpHome(tester, const HomeLoading());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await pumpHome(tester, const HomeError('boom'));
    expect(find.textContaining('boom'), findsOneWidget);
  });

  testWidgets('Up next card starts the training in one tap', (tester) async {
    await pumpHome(
      tester,
      HomeLoaded(
        upNext: UpNext(training: _push, lastDone: DateTime(2026, 12, 18)),
      ),
    );

    expect(find.text('Up next'), findsOneWidget);
    expect(find.text('Push day'), findsOneWidget);
    expect(find.text('5 exercises · last done Dec 18, 2026'), findsOneWidget);
    expect(
      find.text(
        'Bench press, Overhead press, Incline dumbbell press and 2 more',
      ),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Start log'));
    await tester.pumpAndSettle();

    expect(loggerCubit.state.training, _push);
    expect(visited, ['/log/new']);
  });

  testWidgets('Up next card says when a training was never done', (
    tester,
  ) async {
    await pumpHome(tester, HomeLoaded(upNext: UpNext(training: _push)));

    expect(find.text('5 exercises · not done yet'), findsOneWidget);
  });

  testWidgets('Choose another training opens the log start list', (
    tester,
  ) async {
    await pumpHome(tester, HomeLoaded(upNext: UpNext(training: _push)));

    await tester.tap(find.text('Choose another training'));
    await tester.pumpAndSettle();

    expect(visited, ['/log']);
    expect(loggerCubit.state.training, isNull);
  });

  testWidgets('Since last time shows the deltas', (tester) async {
    await pumpHome(tester, const HomeLoaded(sinceLast: _sinceLast));

    expect(find.text('Since last time'), findsOneWidget);
    expect(find.text('4,980 kg'), findsOneWidget);
    expect(find.text('+210 kg vs last time'), findsOneWidget);
    expect(find.text('70 kg × 8 reps'), findsOneWidget);
    expect(find.text('Heaviest set · Barbell row'), findsOneWidget);
    expect(find.text('+2.5 kg vs last time'), findsOneWidget);
  });

  testWidgets('Since last time words a drop and no change without a plus', (
    tester,
  ) async {
    await pumpHome(
      tester,
      const HomeLoaded(
        sinceLast: SinceLastTime(
          trainingName: null,
          date: null,
          volume: 900,
          volumeDelta: -100,
          heaviestExerciseName: 'Squat',
          heaviestKgs: 80,
          heaviestReps: 5,
          heaviestDelta: 0,
        ),
      ),
    );

    expect(find.text('-100 kg vs last time'), findsOneWidget);
    expect(find.text('Same as last time'), findsOneWidget);
  });

  testWidgets('Since last time is hidden until there is a log to compare', (
    tester,
  ) async {
    await pumpHome(tester, const HomeLoaded());

    expect(find.text('Since last time'), findsNothing);
  });

  testWidgets('Goals strip shows progress and the 30 day change', (
    tester,
  ) async {
    await pumpHome(
      tester,
      HomeLoaded(
        goals: [
          _goal('Bench press', kgs: 60, target: 80, before: 57.5),
          _goal('Squat', kgs: 75, target: 90, before: 75),
          _goal(
            'Pull-up',
            kgs: 0,
            target: 0,
            reps: 7,
            goalReps: 10,
            type: GoalType.reps,
            before: 0,
          ),
        ],
      ),
    );

    expect(find.text('Goals'), findsOneWidget);
    expect(find.text('See all'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('60 of 80 kg'), findsOneWidget);
    expect(find.text('+2.5 kg in 30 days'), findsOneWidget);
    expect(find.text('Same as 30 days ago'), findsNWidgets(2));
    expect(find.text('7 of 10 reps'), findsOneWidget);
    expect(
      tester.widgetList<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      ),
      hasLength(3),
    );

    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    expect(visited, ['/goals']);
  });

  testWidgets('a goal without a log yet shows no change', (tester) async {
    await pumpHome(
      tester,
      HomeLoaded(goals: [_goal('Bench press', kgs: 60, target: 80)]),
    );

    expect(find.text('60 of 80 kg'), findsOneWidget);
    expect(find.textContaining('30 days'), findsNothing);
  });

  testWidgets('empty Home sends to adding a training and a goal', (
    tester,
  ) async {
    await pumpHome(tester, const HomeLoaded());

    expect(find.text('No trainings yet'), findsOneWidget);
    expect(find.text('Add one to start logging your sets.'), findsOneWidget);
    expect(find.text('No goals yet'), findsOneWidget);
    expect(
      find.text('Set a target weight or reps for an exercise.'),
      findsOneWidget,
    );
    // One filled button per view.
    expect(find.byType(FilledButton), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Add training'));
    await tester.pumpAndSettle();
    expect(visited, ['/training/new']);
  });

  testWidgets('empty goals button goes to Goals', (tester) async {
    await pumpHome(tester, HomeLoaded(upNext: UpNext(training: _push)));

    await tester.tap(find.widgetWithText(OutlinedButton, 'Add goal'));
    await tester.pumpAndSettle();

    expect(visited, ['/goals']);
  });

  testWidgets('reads in German with comma decimals', (tester) async {
    await pumpHome(
      tester,
      HomeLoaded(
        upNext: UpNext(training: _push, lastDone: DateTime(2026, 12, 18)),
        sinceLast: _sinceLast,
        goals: [_goal('Bankdrücken', kgs: 60, target: 80, before: 57.5)],
      ),
      locale: const Locale('de'),
    );

    expect(find.text('Guten Morgen, Sanny'), findsOneWidget);
    expect(find.text('Als Nächstes'), findsOneWidget);
    expect(find.text('+2,5 kg zum letzten Mal'), findsOneWidget);
    expect(find.text('+2,5 kg in 30 Tagen'), findsOneWidget);
  });

  testWidgets('long Italian text fits a 320 wide phone', (tester) async {
    await pumpHome(
      tester,
      HomeLoaded(
        upNext: UpNext(training: _push, lastDone: DateTime(2026, 12, 18)),
        sinceLast: _sinceLast,
        goals: [
          _goal('Panca piana con manubri', kgs: 60, target: 80, before: 57.5),
        ],
      ),
      locale: const Locale('it'),
      width: 320,
    );

    expect(find.text('+2,5 kg rispetto all\'ultima volta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
