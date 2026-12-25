import 'package:bloc_test/bloc_test.dart';
import 'package:fitsanny/bloc/goal/goal_detail_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_detail_state.dart';
import 'package:fitsanny/model/performance.dart';
import 'package:fitsanny/model/set.dart';
import 'package:fitsanny/repositories/log_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLogRepository extends Mock implements LogRepository {}

void main() {
  late LogRepository repository;
  const latest = LoggedSet(set: Set(exerciseId: 1, reps: 8, kgs: 60));
  const previous = LoggedSet(set: Set(exerciseId: 1, reps: 8, kgs: 57.5));

  setUp(() => repository = MockLogRepository());

  blocTest<GoalDetailCubit, GoalDetailState>(
    'loads the latest and the previous logged set',
    build: () {
      when(
        () => repository.getRecentLoggedSets(3),
      ).thenAnswer((_) async => [latest, previous]);
      return GoalDetailCubit(repository);
    },
    act: (cubit) => cubit.load(3),
    expect: () => [
      isA<GoalDetailLoading>(),
      const GoalDetailLoaded(latest: latest, previous: previous),
    ],
  );

  blocTest<GoalDetailCubit, GoalDetailState>(
    'has no latest set for an exercise that was never logged',
    build: () {
      when(
        () => repository.getRecentLoggedSets(3),
      ).thenAnswer((_) async => const []);
      return GoalDetailCubit(repository);
    },
    act: (cubit) => cubit.load(3),
    expect: () => [isA<GoalDetailLoading>(), const GoalDetailLoaded()],
  );

  blocTest<GoalDetailCubit, GoalDetailState>(
    'reports a failed read',
    build: () {
      when(() => repository.getRecentLoggedSets(3)).thenThrow(Exception('db'));
      return GoalDetailCubit(repository);
    },
    act: (cubit) => cubit.load(3),
    expect: () => [isA<GoalDetailLoading>(), isA<GoalDetailError>()],
  );
}
