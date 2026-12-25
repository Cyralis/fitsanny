import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_state.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/pages/goals/goals_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitsanny/l10n/app_localizations.dart';

class _TestGoalCubit extends Cubit<GoalState> implements GoalCubit {
  _TestGoalCubit(List<Goal> goals) : super(GoalsLoaded(goals));

  final List<int> deletedIds = [];

  @override
  Future<void> loadGoals() async {}

  @override
  Future<void> addGoal(Goal goal) async {}

  @override
  Future<void> updateGoal(Goal goal) async {}

  @override
  Future<void> deleteGoal(int id) async {
    deletedIds.add(id);
    final current = state;
    if (current is GoalsLoaded) {
      emit(GoalsLoaded(current.goals.where((g) => g.id != id).toList()));
    }
  }
}

class _TestExerciseNameCubit extends Cubit<ExerciseNamesState>
    implements ExerciseNameCubit {
  _TestExerciseNameCubit()
    : super(const ExerciseNamesLoaded([ExerciseName(id: 7, name: 'Squat')]));

  @override
  Future<void> loadExerciseNames() async {}

  @override
  Future<void> addExerciseName(
    String name, {
    Function(int)? onComplete,
    Function()? onBackupFailed,
  }) async {}
}

Widget _page(_TestGoalCubit goalCubit) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<GoalCubit>.value(value: goalCubit),
      BlocProvider<ExerciseNameCubit>.value(value: _TestExerciseNameCubit()),
    ],
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      home: const Scaffold(body: GoalsPage()),
    ),
  );
}

const _goal = Goal(id: 1, exerciseId: 7, reps: 5, kgs: 100);

void main() {
  testWidgets('cancelling the delete confirmation keeps the goal', (
    tester,
  ) async {
    final goalCubit = _TestGoalCubit([_goal]);
    await tester.pumpWidget(_page(goalCubit));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete goal?'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Delete goal?'), findsNothing);
    expect(goalCubit.deletedIds, isEmpty);
    expect(find.text('Squat'), findsOneWidget);
  });

  testWidgets('confirming the delete confirmation deletes the goal', (
    tester,
  ) async {
    final goalCubit = _TestGoalCubit([_goal]);
    await tester.pumpWidget(_page(goalCubit));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete goal?'), findsNothing);
    expect(goalCubit.deletedIds, [1]);
    expect(find.text('Squat'), findsNothing);
    expect(find.text('No goals yet'), findsOneWidget);
  });
}
