import 'package:equatable/equatable.dart';
import 'package:fitsanny/bloc/database/backup_or_throw.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/repositories/training_repository.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'training_state.dart';

class TrainingCubit extends Cubit<TrainingState> {
  final TrainingRepository _trainingRepository;
  final FileService _fileService;
  final DatabaseCubit _databaseCubit;

  TrainingCubit({
    required TrainingRepository repository,
    required FileService fileService,
    required DatabaseCubit databaseCubit,
  }) : _trainingRepository = repository,
       _fileService = fileService,
       _databaseCubit = databaseCubit,
       super(TrainingsInitial());

  Future<void> loadTrainings() async {
    try {
      final trainings = await _trainingRepository.getTrainings();
      emit(TrainingsLoaded(trainings));
    } catch (e) {
      emit(TrainingsError('Failed to load trainings: $e'));
    }
  }

  void startNewTraining(Training training) {
    emit(NewTraining(training: training));
  }

  Future<void> addTraining(
    Training training, {
    Function(bool)? onComplete,
  }) async {
    if (state is NewTraining) {
      try {
        await _trainingRepository.insertTraining(training);
        onComplete?.call(await _backupAndReload());
      } catch (e) {
        onComplete?.call(false);
        debugPrint(e.toString()); //TODO - Snackbar
      }
    }
  }

  Future<void> removeTraining(int id, {Function(bool)? onBackedUp}) async {
    try {
      if (await _trainingRepository.deleteTraining(id)) {
        onBackedUp?.call(await _backupAndReload());
      } else {
        // Nothing was deleted; show the list as it is.
        await loadTrainings();
      }
    } catch (e) {
      debugPrint(e.toString()); //TODO - Snackbar
      await loadTrainings();
    }
  }

  Future<void> updateTraining(
    Training training, {
    Function(bool)? onComplete,
  }) async {
    try {
      await _trainingRepository.updateTraining(training);
      onComplete?.call(await _backupAndReload());
    } catch (e) {
      onComplete?.call(false);
      debugPrint(e.toString()); //TODO - Snackbar
    }
  }

  /// Runs after a successful write. Returns false if the backup failed.
  Future<bool> _backupAndReload() async {
    // Blocks a second Save and drops a dismissed row while the backup runs.
    emit(TrainingsLoading());
    String? backupError;
    try {
      await backupOrThrow(_fileService, _databaseCubit);
    } catch (e) {
      backupError = 'Training saved locally, but backup failed: $e';
      debugPrint(backupError);
    }
    final trainings = await _trainingRepository.getTrainings();
    if (backupError != null) emit(TrainingsError(backupError));
    // Always end loaded: the change is in the database.
    emit(TrainingsLoaded(trainings));
    return backupError == null;
  }

  void addExerciseToNewTraining(Exercise exercise) {
    if (state is NewTraining) {
      final currentState = state as NewTraining;
      // Create a new list with the added exercise to ensure state equality is updated
      final updatedExercises = [
        ...currentState.newTraining.exercises,
        exercise,
      ];
      final updatedTraining = currentState.newTraining.copyWith(
        exercises: updatedExercises,
      );
      // Emit a new NewTraining state to trigger rebuild and preserve form state
      emit(NewTraining(training: updatedTraining));
    }
  }

  void changeExerciseInNewTraining(int index, int exerciseNameId) {
    if (state is NewTraining) {
      final currentState = state as NewTraining;
      final updatedExercises = [...currentState.newTraining.exercises];
      if (index >= 0 && index < updatedExercises.length) {
        updatedExercises[index] = updatedExercises[index].copyWith(
          exerciseNameId: exerciseNameId,
        );
        final updatedTraining = currentState.newTraining.copyWith(
          exercises: updatedExercises,
        );
        emit(NewTraining(training: updatedTraining));
      }
    }
  }
}

extension TrainingProvider on TrainingCubit {
  static BlocProvider<TrainingCubit> get provider =>
      BlocProvider<TrainingCubit>(
        create: (context) {
          final databaseCubit = context.read<DatabaseCubit>();
          if (databaseCubit.database == null) {
            throw StateError('Database not initialized');
          }
          return TrainingCubit(
            repository: TrainingRepository(databaseCubit.database!),
            fileService: FileService(),
            databaseCubit: databaseCubit,
          );
        },
      );
}
