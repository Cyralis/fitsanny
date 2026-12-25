import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_state.dart';
import 'package:fitsanny/bloc/settings/settings_cubit.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/pages/goals/goals_page.dart';
import 'package:fitsanny/pages/profile/profile_page.dart';
import 'package:fitsanny/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite/sqflite.dart';

class _GoalCubit extends Cubit<GoalState> implements GoalCubit {
  _GoalCubit([List<Goal> goals = const []]) : super(GoalsLoaded(goals));

  final List<int> deleted = [];

  @override
  Future<void> loadGoals() async {}

  @override
  Future<void> deleteGoal(int id) async => deleted.add(id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ExerciseNameCubit extends Cubit<ExerciseNamesState>
    implements ExerciseNameCubit {
  _ExerciseNameCubit()
    : super(const ExerciseNamesLoaded([ExerciseName(id: 7, name: 'Squat')]));

  @override
  Future<void> loadExerciseNames() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockDatabase extends Mock implements Database {}

class _DatabaseCubit extends Cubit<DatabaseState> implements DatabaseCubit {
  _DatabaseCubit() : super(InitialDatabaseState());

  // Unstubbed queries fail, which the Home screen reports as an error state.
  @override
  final Database database = _MockDatabase();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  /// Mounts the real router at [location] with the shell, the way the app
  /// runs.
  Future<_GoalCubit> pumpApp(
    WidgetTester tester,
    String location, {
    List<Goal> goals = const [],
  }) async {
    final goal = _GoalCubit(goals);
    final cubits = <Cubit<Object?>>[
      goal,
      _ExerciseNameCubit(),
      SettingsCubit(),
      _DatabaseCubit(),
    ];
    for (final cubit in cubits) {
      addTearDown(cubit.close);
    }
    router.go(location);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<GoalCubit>.value(value: goal),
          BlocProvider<ExerciseNameCubit>.value(
            value: cubits[1] as ExerciseNameCubit,
          ),
          BlocProvider<SettingsCubit>.value(value: cubits[2] as SettingsCubit),
          BlocProvider<DatabaseCubit>.value(value: cubits[3] as DatabaseCubit),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return goal;
  }

  Future<void> pumpProfile(WidgetTester tester, {Locale? locale}) async {
    final settings = SettingsCubit();
    final goal = _GoalCubit();
    final names = _ExerciseNameCubit();
    addTearDown(settings.close);
    addTearDown(goal.close);
    addTearDown(names.close);

    router.go('/profile');
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SettingsCubit>.value(value: settings),
          BlocProvider<GoalCubit>.value(value: goal),
          BlocProvider<ExerciseNameCubit>.value(value: names),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tapping the Goals row opens the Goals list', (tester) async {
    await pumpProfile(tester);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.byType(GoalsPage), findsNothing);

    await tester.tap(find.widgetWithText(ListTile, 'Goals'));
    await tester.pumpAndSettle();

    expect(find.byType(GoalsPage), findsOneWidget);
  });

  testWidgets('Back from Goals returns to Profile', (tester) async {
    await pumpProfile(tester);
    await tester.tap(find.widgetWithText(ListTile, 'Goals'));
    await tester.pumpAndSettle();

    router.pop();
    await tester.pumpAndSettle();

    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.byType(GoalsPage), findsNothing);
  });

  testWidgets('Profile opened from the shell: Goals shows, Back returns', (
    tester,
  ) async {
    await pumpApp(tester, '/home');
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, 'Goals'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(GoalsPage), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.byType(GoalsPage), findsNothing);
  });

  group('deleting a goal from its edit form', () {
    const squat = Goal(id: 3, exerciseId: 7, reps: 10, kgs: 60);

    Future<void> deleteFromList(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete goal'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
    }

    testWidgets('from Profile > Goals stays in that list', (tester) async {
      final goal = await pumpApp(tester, '/home', goals: const [squat]);
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Goals'));
      await tester.pumpAndSettle();

      await deleteFromList(tester);

      expect(goal.deleted, [3]);
      expect(tester.takeException(), isNull);
      expect(find.byType(GoalsPage), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
    });

    testWidgets('from the Goals tab returns to the tab', (tester) async {
      final goal = await pumpApp(tester, '/goals', goals: const [squat]);

      await deleteFromList(tester);

      expect(goal.deleted, [3]);
      expect(find.byType(GoalsPage), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    });
  });

  testWidgets('the Goals row label is localized', (tester) async {
    await pumpProfile(tester, locale: const Locale('de'));
    expect(find.widgetWithText(ListTile, 'Ziele'), findsOneWidget);
  });
}
