import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/home/charts/chart_data.dart';
import 'package:fitsanny/pages/home/home_state.dart';
import 'package:fitsanny/repositories/exercise_name_repository.dart';
import 'package:fitsanny/repositories/goal_repository.dart';
import 'package:fitsanny/repositories/log_repository.dart';
import 'package:fitsanny/repositories/training_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// How many goals the strip on Home shows.
const homeGoalCount = 3;

/// The window a goal's change is measured over.
const homeGoalWindow = Duration(days: 30);

/// The training to do next: one never done first, then the one done longest
/// ago. Trainings that tie keep their list order.
UpNext? pickUpNext(List<Training> trainings, Map<int, DateTime> lastDone) {
  if (trainings.isEmpty) return null;
  var next = trainings.first;
  for (final training in trainings.skip(1)) {
    final date = lastDone[training.id];
    final best = lastDone[next.id];
    if (date == null) {
      if (best != null) next = training;
    } else if (best != null && date.isBefore(best)) {
      next = training;
    }
  }
  return UpNext(training: next, lastDone: lastDone[next.id]);
}

class HomeCubit extends Cubit<HomeState> {
  HomeCubit({
    required GoalRepository goalRepository,
    required LogRepository logRepository,
    required ExerciseNameRepository exerciseNameRepository,
    required TrainingRepository trainingRepository,
    DateTime Function() clock = DateTime.now,
  }) : _goalRepository = goalRepository,
       _logRepository = logRepository,
       _exerciseNameRepository = exerciseNameRepository,
       _trainingRepository = trainingRepository,
       _clock = clock,
       super(const HomeLoading());

  final GoalRepository _goalRepository;
  final LogRepository _logRepository;
  final ExerciseNameRepository _exerciseNameRepository;
  final TrainingRepository _trainingRepository;
  final DateTime Function() _clock;

  Future<void> load() async {
    emit(const HomeLoading());
    try {
      final trainings = await _trainingRepository.getTrainings();
      final lastDone = await _logRepository.getLastDoneByTraining();
      final sinceLast = await _logRepository.getSinceLastTime();

      final windowStart = _clock().subtract(homeGoalWindow);
      final goals = (await _goalRepository.getGoals()).take(homeGoalCount);
      final goalData = <ChartData>[];
      for (final goal in goals) {
        final latestSet = await _logRepository.getLatestSetForExercise(
          goal.exerciseId,
        );
        final previousSet = await _logRepository.getLatestSetForExercise(
          goal.exerciseId,
          asOf: windowStart,
        );
        final exerciseName = await _exerciseNameRepository.getExerciseName(
          goal.exerciseId,
        );
        goalData.add(
          ChartData(
            goal: goal,
            latestSet: latestSet,
            previousSet: previousSet,
            exerciseName: exerciseName?.name ?? 'Unknown Exercise',
          ),
        );
      }

      emit(
        HomeLoaded(
          upNext: pickUpNext(trainings, lastDone),
          sinceLast: sinceLast,
          goals: goalData,
        ),
      );
    } catch (e) {
      emit(HomeError(e.toString()));
    }
  }
}

class HomeProvider {
  static BlocProvider<HomeCubit> get provider => BlocProvider<HomeCubit>(
    create: (context) {
      final db = BlocProvider.of<DatabaseCubit>(context).database!;
      return HomeCubit(
        goalRepository: GoalRepository(db),
        logRepository: LogRepository(db),
        exerciseNameRepository: ExerciseNameRepository(db),
        trainingRepository: TrainingRepository(db),
      )..load();
    },
  );
}
