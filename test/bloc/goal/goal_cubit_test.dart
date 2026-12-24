import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_state.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/repositories/goal_repository.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGoalRepository extends Mock implements GoalRepository {}

class MockFileService extends Mock implements FileService {}

class MockDatabaseCubit extends Mock implements DatabaseCubit {}

void main() {
  late GoalRepository repository;
  late FileService fileService;
  late DatabaseCubit databaseCubit;
  late GoalCubit cubit;
  const goal = Goal(id: 1, exerciseId: 2, reps: 8, kgs: 40);

  setUp(() {
    repository = MockGoalRepository();
    fileService = MockFileService();
    databaseCubit = MockDatabaseCubit();
    when(() => databaseCubit.databasePath).thenAnswer((_) async => 'db/path');
    when(() => fileService.backupDatabase(any())).thenAnswer((_) async => true);
    when(() => repository.getGoals()).thenAnswer((_) async => const [goal]);
    when(() => repository.insertGoal(goal)).thenAnswer((_) async => goal);
    when(() => repository.updateGoal(goal)).thenAnswer((_) async => 1);
    when(() => repository.deleteGoal(goal.id!)).thenAnswer((_) async => 1);
    cubit = GoalCubit(repository, fileService, databaseCubit);
  });

  test('backs up after each successful goal write', () async {
    await cubit.addGoal(goal);
    await cubit.updateGoal(goal);
    await cubit.deleteGoal(goal.id!);

    verify(() => fileService.backupDatabase('db/path')).called(3);
    expect(cubit.state, isA<GoalsLoaded>());
    await cubit.close();
  });

  test(
    'surfaces an unavailable backup after preserving the goal write',
    () async {
      when(
        () => fileService.backupDatabase(any()),
      ).thenAnswer((_) async => false);

      await cubit.addGoal(goal);

      verify(() => repository.insertGoal(goal)).called(1);
      expect(cubit.state, isA<GoalError>());
      expect((cubit.state as GoalError).message, contains('Goal saved'));
      await cubit.close();
    },
  );
}
