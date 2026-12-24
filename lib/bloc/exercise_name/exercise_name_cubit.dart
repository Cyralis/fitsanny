import 'package:equatable/equatable.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/repositories/exercise_name_repository.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'exercise_name_state.dart';

class ExerciseNameCubit extends Cubit<ExerciseNamesState> {
  final ExerciseNameRepository _exerciseNameRepository;
  final FileService _fileService;
  final DatabaseCubit _databaseCubit;

  ExerciseNameCubit({
    required ExerciseNameRepository repository,
    required FileService fileService,
    required DatabaseCubit databaseCubit,
  }) : _exerciseNameRepository = repository,
       _fileService = fileService,
       _databaseCubit = databaseCubit,
       super(ExerciseNamesInitial());

  Future<void> loadExerciseNames() async {
    final exerciseNames = await _exerciseNameRepository.getExerciseNames();
    emit(ExerciseNamesLoaded(exerciseNames));
  }

  Future<void> addExerciseName(
    String name, {
    Function(int)? onComplete,
    Function()? onBackupFailed,
  }) async {
    final int insertedId;
    try {
      insertedId = await _exerciseNameRepository.addExerciseName(name);
    } catch (e) {
      emit(ExerciseNamesError('Failed to add exercise name: $e'));
      return;
    }

    // The name is saved either way; a failed backup is reported to the caller only.
    try {
      await _backupDatabase();
    } catch (e) {
      debugPrint('Exercise saved locally, but backup failed: $e');
      onBackupFailed?.call();
    }

    try {
      // Fetch the updated list, then hand the new id to the caller
      final exerciseNames = await _exerciseNameRepository.getExerciseNames();
      emit(ExerciseNamesLoaded(exerciseNames));
      onComplete?.call(insertedId);
    } catch (e) {
      emit(ExerciseNamesError('Failed to load exercise names: $e'));
    }
  }

  Future<void> _backupDatabase() async {
    final backedUp = await _fileService.backupDatabase(
      await _databaseCubit.databasePath,
    );
    if (!backedUp) throw StateError('Backup storage is unavailable');
  }
}

extension ExerciseNamesProvider on ExerciseNameCubit {
  static BlocProvider<ExerciseNameCubit> get provider =>
      BlocProvider<ExerciseNameCubit>(
        create: (context) {
          final databaseCubit = context.read<DatabaseCubit>();
          if (databaseCubit.database == null) {
            throw StateError('Database not initialized');
          }
          return ExerciseNameCubit(
            repository: ExerciseNameRepository(databaseCubit.database!),
            fileService: FileService(),
            databaseCubit: databaseCubit,
          );
        },
      );
}
