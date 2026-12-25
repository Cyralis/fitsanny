import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_state.dart';
import 'package:fitsanny/components/form_stepper.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/pages/goals/goals_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestGoalCubit extends Cubit<GoalState> implements GoalCubit {
  _TestGoalCubit(List<Goal> goals) : super(GoalsLoaded(goals));

  final List<int> deletedIds = [];
  Goal? addedGoal;
  Goal? updatedGoal;

  @override
  Future<void> loadGoals() async {}

  @override
  Future<void> addGoal(Goal goal) async {
    addedGoal = goal;
  }

  @override
  Future<void> updateGoal(Goal goal) async {
    updatedGoal = goal;
  }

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
const squatWeightGoal = Goal(id: 1, exerciseId: 7, reps: 10, kgs: 60.0);

void main() {
  group('delete confirmation', () {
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
  });

  group('free-weight goals', () {
    testWidgets('shows free weight subtitle for a goal saved at 0 kg', (
      tester,
    ) async {
      const freeWeightGoal = Goal(id: 2, exerciseId: 7, reps: 12, kgs: 0);
      await tester.pumpWidget(_page(_TestGoalCubit([freeWeightGoal])));
      await tester.pumpAndSettle();

      expect(find.text('Free weight × 12 reps'), findsOneWidget);
      expect(find.textContaining('0 kg'), findsNothing);
    });

    testWidgets('still shows kg subtitle for a goal with a weight', (
      tester,
    ) async {
      await tester.pumpWidget(_page(_TestGoalCubit([squatWeightGoal])));
      await tester.pumpAndSettle();

      expect(find.text('60 kg × 10 reps'), findsOneWidget);
      expect(find.textContaining('Free weight'), findsNothing);
    });

    testWidgets('saves an edited goal with 0 kg as free weight', (
      tester,
    ) async {
      final goalCubit = _TestGoalCubit([squatWeightGoal]);
      await tester.pumpWidget(_page(goalCubit));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();

      final kgsField = find.descendant(
        of: find.byType(FormStepper).first,
        matching: find.byType(TextField),
      );
      await tester.enterText(kgsField, '0');
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(goalCubit.updatedGoal, isNotNull);
      expect(goalCubit.updatedGoal!.kgs, 0);
      expect(goalCubit.updatedGoal!.reps, 10);
      expect(goalCubit.updatedGoal!.exerciseId, 7);
    });

    testWidgets('decrementing the weight stepper reaches 0 kg and saves', (
      tester,
    ) async {
      final goalCubit = _TestGoalCubit([squatWeightGoal]);
      await tester.pumpWidget(_page(goalCubit));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();

      final kgsField = find.descendant(
        of: find.byType(FormStepper).first,
        matching: find.byType(TextField),
      );
      await tester.enterText(kgsField, '1');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Decrease').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Decrease').first);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(goalCubit.updatedGoal!.kgs, 0);
    });

    testWidgets('rejects a blank weight', (tester) async {
      final goalCubit = _TestGoalCubit([squatWeightGoal]);
      await tester.pumpWidget(_page(goalCubit));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();

      final kgsField = find.descendant(
        of: find.byType(FormStepper).first,
        matching: find.byType(TextField),
      );
      await tester.enterText(kgsField, '');
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(goalCubit.updatedGoal, isNull);
      expect(find.text('Enter a valid number'), findsOneWidget);
    });
  });
}
