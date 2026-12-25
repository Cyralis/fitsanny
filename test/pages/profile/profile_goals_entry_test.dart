import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_state.dart';
import 'package:fitsanny/bloc/settings/settings_cubit.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/pages/goals/goals_page.dart';
import 'package:fitsanny/pages/profile/profile_page.dart';
import 'package:fitsanny/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _GoalCubit extends Cubit<GoalState> implements GoalCubit {
  _GoalCubit() : super(const GoalsLoaded([]));

  @override
  Future<void> loadGoals() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ExerciseNameCubit extends Cubit<ExerciseNamesState>
    implements ExerciseNameCubit {
  _ExerciseNameCubit() : super(const ExerciseNamesLoaded([]));

  @override
  Future<void> loadExerciseNames() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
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

  testWidgets('the Goals row label is localized', (tester) async {
    await pumpProfile(tester, locale: const Locale('de'));
    expect(find.widgetWithText(ListTile, 'Ziele'), findsOneWidget);
  });
}
