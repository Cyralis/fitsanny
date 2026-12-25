import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/model/set.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/home/home_cubit.dart';
import 'package:fitsanny/pages/home/home_state.dart';
import 'package:fitsanny/repositories/exercise_name_repository.dart';
import 'package:fitsanny/repositories/goal_repository.dart';
import 'package:fitsanny/repositories/log_repository.dart';
import 'package:fitsanny/repositories/training_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _GoalRepository extends Mock implements GoalRepository {}

class _LogRepository extends Mock implements LogRepository {}

class _ExerciseNameRepository extends Mock implements ExerciseNameRepository {}

class _TrainingRepository extends Mock implements TrainingRepository {}

Training _training(int id, String title) => Training(
  id: id,
  title: title,
  exercises: const [Exercise(exerciseNameId: 1, reps: 8, kgs: 20)],
);

void main() {
  group('pickUpNext', () {
    final push = _training(1, 'Push day');
    final leg = _training(2, 'Leg day');
    final pull = _training(3, 'Pull day');

    test('is null without trainings', () {
      expect(pickUpNext([], {}), isNull);
    });

    test('picks the training done longest ago', () {
      final upNext = pickUpNext(
        [push, leg, pull],
        {
          1: DateTime(2026, 12, 18),
          2: DateTime(2026, 12, 20),
          3: DateTime(2026, 12, 22),
        },
      );

      expect(upNext!.training, push);
      expect(upNext.lastDone, DateTime(2026, 12, 18));
    });

    test('picks a training that was never done first', () {
      final upNext = pickUpNext(
        [push, leg, pull],
        {1: DateTime(2026, 12, 18), 3: DateTime(2026, 12, 22)},
      );

      expect(upNext!.training, leg);
      expect(upNext.lastDone, isNull);
    });

    test('keeps the list order when dates tie', () {
      final upNext = pickUpNext([leg, push], {});

      expect(upNext!.training, leg);
    });
  });

  group('HomeCubit.load', () {
    late _GoalRepository goals;
    late _LogRepository logs;
    late _ExerciseNameRepository names;
    late _TrainingRepository trainings;
    late HomeCubit cubit;
    final now = DateTime(2026, 12, 25, 9);

    setUp(() {
      goals = _GoalRepository();
      logs = _LogRepository();
      names = _ExerciseNameRepository();
      trainings = _TrainingRepository();
      cubit = HomeCubit(
        goalRepository: goals,
        logRepository: logs,
        exerciseNameRepository: names,
        trainingRepository: trainings,
        clock: () => now,
      );
      when(() => trainings.getTrainings()).thenAnswer((_) async => []);
      when(() => logs.getLastDoneByTraining()).thenAnswer((_) async => {});
      when(() => logs.getSinceLastTime()).thenAnswer((_) async => null);
      when(() => goals.getGoals()).thenAnswer((_) async => []);
    });

    tearDown(() => cubit.close());

    test('loads an empty home', () async {
      await cubit.load();

      expect(cubit.state, const HomeLoaded());
    });

    test('shows only the first three goals with their 30 day change', () async {
      final goalList = [
        for (var i = 1; i <= 4; i++)
          Goal(id: i, exerciseId: i, reps: 5, kgs: 80, type: GoalType.weight),
      ];
      when(() => goals.getGoals()).thenAnswer((_) async => goalList);
      when(
        () => logs.getLatestSetForExercise(any()),
      ).thenAnswer((_) async => const Set(exerciseId: 1, reps: 5, kgs: 60));
      when(
        () => logs.getLatestSetForExercise(
          any(),
          asOf: now.subtract(const Duration(days: 30)),
        ),
      ).thenAnswer((_) async => const Set(exerciseId: 1, reps: 5, kgs: 57.5));
      when(
        () => names.getExerciseName(any()),
      ).thenAnswer((_) async => const ExerciseName(id: 1, name: 'Bench press'));

      await cubit.load();

      final state = cubit.state as HomeLoaded;
      expect(state.goals.map((g) => g.goal.id), [1, 2, 3]);
      expect(state.goals.first.exerciseName, 'Bench press');
      expect(state.goals.first.latestSet!.kgs, 60);
      expect(state.goals.first.previousSet!.kgs, 57.5);
    });

    test('emits an error when a query fails', () async {
      when(() => trainings.getTrainings()).thenThrow(Exception('boom'));

      await cubit.load();

      expect(cubit.state, isA<HomeError>());
    });
  });
}
