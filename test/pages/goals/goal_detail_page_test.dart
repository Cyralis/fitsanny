import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_detail_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_detail_state.dart';
import 'package:fitsanny/bloc/goal/goal_state.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/model/performance.dart';
import 'package:fitsanny/model/set.dart';
import 'package:fitsanny/pages/goals/goal_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestGoalCubit extends Cubit<GoalState> implements GoalCubit {
  _TestGoalCubit(List<Goal> goals) : super(GoalsLoaded(goals));

  @override
  Future<void> loadGoals() async {}

  @override
  Future<void> addGoal(Goal goal) async {}

  @override
  Future<void> updateGoal(Goal goal) async {}

  @override
  Future<void> deleteGoal(int id) async {}
}

class _TestDetailCubit extends Cubit<GoalDetailState>
    implements GoalDetailCubit {
  _TestDetailCubit(super.initial);

  final List<int> loaded = [];

  @override
  Future<void> load(int exerciseNameId) async => loaded.add(exerciseNameId);
}

class _TestExerciseNameCubit extends Cubit<ExerciseNamesState>
    implements ExerciseNameCubit {
  _TestExerciseNameCubit()
    : super(const ExerciseNamesLoaded([ExerciseName(id: 7, name: 'Bench')]));

  @override
  Future<void> loadExerciseNames() async {}

  @override
  Future<void> addExerciseName(
    String name, {
    Function(int)? onComplete,
    Function()? onBackupFailed,
  }) async {}
}

LoggedSet _logged(double kgs, int reps, [DateTime? date]) => LoggedSet(
  set: Set(exerciseId: 1, reps: reps, kgs: kgs),
  date: date ?? DateTime(2026, 12, 18),
);

Future<_TestDetailCubit> _pump(
  WidgetTester tester,
  Goal goal,
  GoalDetailState detail, {
  Locale locale = const Locale('en'),
}) async {
  final detailCubit = _TestDetailCubit(detail);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<GoalCubit>.value(value: _TestGoalCubit([goal])),
        BlocProvider<ExerciseNameCubit>.value(value: _TestExerciseNameCubit()),
        BlocProvider<GoalDetailCubit>.value(value: detailCubit),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: GoalDetailPage(goalId: goal.id!),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return detailCubit;
}

const _weightGoal = Goal(id: 4, exerciseId: 7, reps: 8, kgs: 80);

void main() {
  testWidgets('shows progress as words beside the bar, last value and delta', (
    tester,
  ) async {
    final cubit = await _pump(
      tester,
      _weightGoal,
      GoalDetailLoaded(
        latest: _logged(60, 8),
        previous: _logged(57.5, 8, DateTime(2026, 12, 11)),
      ),
    );

    expect(find.text('Bench'), findsOneWidget);
    expect(find.text('60 of 80 kg'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('Target: 80 kg × 8 reps'), findsOneWidget);
    expect(
      find.text('Last logged: 60 kg × 8 reps on Dec 18, 2026'),
      findsOneWidget,
    );
    expect(find.text('+2.5 kg vs last time'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0.75,
    );
    expect(cubit.loaded, [7]);
  });

  testWidgets('names a drop and an unchanged weight in words', (tester) async {
    await _pump(
      tester,
      _weightGoal,
      GoalDetailLoaded(latest: _logged(55, 8), previous: _logged(57.5, 8)),
    );
    expect(find.text('−2.5 kg vs last time'), findsOneWidget);

    await _pump(
      tester,
      _weightGoal,
      GoalDetailLoaded(latest: _logged(57.5, 8), previous: _logged(57.5, 6)),
    );
    expect(find.text('Same weight as last time'), findsOneWidget);
  });

  testWidgets('shows no delta after a single logged session', (tester) async {
    await _pump(tester, _weightGoal, GoalDetailLoaded(latest: _logged(60, 8)));
    expect(find.textContaining('vs last time'), findsNothing);
    expect(find.textContaining('Same'), findsNothing);
  });

  testWidgets('caps progress at 100% when the target is passed', (
    tester,
  ) async {
    await _pump(tester, _weightGoal, GoalDetailLoaded(latest: _logged(85, 8)));
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('85 of 80 kg'), findsOneWidget);
  });

  testWidgets('a reps goal counts reps', (tester) async {
    await _pump(
      tester,
      const Goal(id: 4, exerciseId: 7, reps: 10, kgs: 0, type: GoalType.reps),
      GoalDetailLoaded(latest: _logged(0, 7), previous: _logged(0, 6)),
    );
    expect(find.text('7 of 10 reps'), findsOneWidget);
    expect(find.text('70%'), findsOneWidget);
    expect(find.text('+1 rep vs last time'), findsOneWidget);
  });

  testWidgets('a free-weight goal counts reps, not kg', (tester) async {
    await _pump(
      tester,
      const Goal(id: 4, exerciseId: 7, reps: 12, kgs: 0),
      GoalDetailLoaded(latest: _logged(0, 9), previous: _logged(0, 7)),
    );
    expect(find.text('9 of 12 reps'), findsOneWidget);
    expect(find.text('Target: Free weight × 12 reps'), findsOneWidget);
    expect(
      find.text('Last logged: Free weight × 9 reps on Dec 18, 2026'),
      findsOneWidget,
    );
    expect(find.text('+2 reps vs last time'), findsOneWidget);
    expect(find.textContaining(' kg'), findsNothing);
  });

  testWidgets('says so when the exercise was never logged', (tester) async {
    await _pump(tester, _weightGoal, const GoalDetailLoaded());
    expect(find.text('Not logged yet'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    expect(find.textContaining('Last logged'), findsNothing);
  });

  testWidgets('shows a spinner while loading and the error in words', (
    tester,
  ) async {
    final loading = _TestDetailCubit(GoalDetailLoading());
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<GoalCubit>.value(value: _TestGoalCubit([_weightGoal])),
          BlocProvider<ExerciseNameCubit>.value(
            value: _TestExerciseNameCubit(),
          ),
          BlocProvider<GoalDetailCubit>.value(value: loading),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: GoalDetailPage(goalId: 4),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    loading.emit(const GoalDetailError('boom'));
    await tester.pump();
    expect(find.text('Error: boom'), findsOneWidget);
  });

  testWidgets('reads in German with the weight written out', (tester) async {
    await _pump(
      tester,
      _weightGoal,
      GoalDetailLoaded(latest: _logged(60, 8), previous: _logged(57.5, 8)),
      locale: const Locale('de'),
    );
    expect(find.text('60 von 80 kg'), findsOneWidget);
    expect(find.text('+2,5 kg zum letzten Mal'), findsOneWidget);
  });
}
