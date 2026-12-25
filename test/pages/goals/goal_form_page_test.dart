import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_state.dart';
import 'package:fitsanny/components/form_stepper.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/pages/goals/goal_form_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _TestGoalCubit extends Cubit<GoalState> implements GoalCubit {
  _TestGoalCubit() : super(const GoalsLoaded([]));

  Goal? added;
  Goal? updated;
  final List<int> deleted = [];

  @override
  Future<void> loadGoals() async {}

  @override
  Future<void> addGoal(Goal goal) async => added = goal;

  @override
  Future<void> updateGoal(Goal goal) async => updated = goal;

  @override
  Future<void> deleteGoal(int id) async => deleted.add(id);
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

const _goal = Goal(id: 3, exerciseId: 7, reps: 10, kgs: 60);

Future<_TestGoalCubit> _pump(WidgetTester tester, {Goal? goal}) async {
  final cubit = _TestGoalCubit();
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () => context.push('/form'),
            child: const Text('open'),
          ),
        ),
      ),
      GoRoute(
        path: '/form',
        builder: (context, state) => GoalFormPage(goal: goal),
      ),
      GoRoute(
        path: '/goals',
        builder: (context, state) => const Text('goals tab'),
      ),
    ],
  );
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<GoalCubit>.value(value: cubit),
        BlocProvider<ExerciseNameCubit>.value(value: _TestExerciseNameCubit()),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return cubit;
}

Finder _stepperInput(int index) => find.descendant(
  of: find.byType(FormStepper).at(index),
  matching: find.byType(TextField),
);

void main() {
  group('add', () {
    testWidgets('is a page titled Add goal with Save and no delete', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.widgetWithText(AppBar, 'Add goal'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
      expect(find.text('Delete goal'), findsNothing);
    });

    testWidgets('asks for an exercise in words and does not save', (
      tester,
    ) async {
      final cubit = await _pump(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Choose an exercise'), findsWidgets);
      expect(cubit.added, isNull);
      expect(find.widgetWithText(AppBar, 'Add goal'), findsOneWidget);
    });
  });

  group('invalid values', () {
    testWidgets('a blank weight says what to enter, including free weight', (
      tester,
    ) async {
      final cubit = await _pump(tester, goal: _goal);

      await tester.enterText(_stepperInput(0), '');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(
        find.text('Enter a weight of 0 kg or more. Use 0 kg for free weight.'),
        findsOneWidget,
      );
      expect(cubit.updated, isNull);
    });

    testWidgets('blank reps say what to enter', (tester) async {
      final cubit = await _pump(tester, goal: _goal);

      await tester.enterText(_stepperInput(1), '');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Enter the reps as a whole number.'), findsOneWidget);
      expect(cubit.updated, isNull);
    });

    testWidgets('both messages show together and clear once fixed', (
      tester,
    ) async {
      final cubit = await _pump(tester, goal: _goal);

      await tester.enterText(_stepperInput(0), '');
      await tester.enterText(_stepperInput(1), '');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('free weight'), findsOneWidget);
      expect(find.textContaining('whole number'), findsOneWidget);

      await tester.enterText(_stepperInput(0), '0');
      await tester.enterText(_stepperInput(1), '5');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(cubit.updated?.kgs, 0);
      expect(cubit.updated?.reps, 5);
    });
  });

  group('edit', () {
    testWidgets('is titled Edit goal and offers Delete goal above Save', (
      tester,
    ) async {
      await _pump(tester, goal: _goal);

      expect(find.widgetWithText(AppBar, 'Edit goal'), findsOneWidget);
      final delete = tester.getTopLeft(find.text('Delete goal'));
      final save = tester.getTopLeft(find.widgetWithText(FilledButton, 'Save'));
      expect(delete.dy, lessThan(save.dy));
    });

    testWidgets('saving with free weight (0 kg) stores 0 and returns', (
      tester,
    ) async {
      final cubit = await _pump(tester, goal: _goal);

      await tester.enterText(_stepperInput(0), '0');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(cubit.updated, const Goal(id: 3, exerciseId: 7, reps: 10, kgs: 0));
      expect(find.byType(GoalFormPage), findsNothing);
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('delete asks first, then removes the goal and leaves', (
      tester,
    ) async {
      final cubit = await _pump(tester, goal: _goal);

      await tester.tap(find.text('Delete goal'));
      await tester.pumpAndSettle();
      expect(find.text('Delete goal?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(cubit.deleted, isEmpty);
      expect(find.byType(GoalFormPage), findsOneWidget);

      await tester.tap(find.text('Delete goal'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(cubit.deleted, [3]);
      expect(find.text('goals tab'), findsOneWidget);
    });
  });
}
