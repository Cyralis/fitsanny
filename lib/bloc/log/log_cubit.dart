import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:fitsanny/bloc/database/backup_or_throw.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/model/log.dart';
import 'package:fitsanny/model/recent_exercise.dart';
import 'package:fitsanny/model/set.dart';
import 'package:fitsanny/repositories/log_repository.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'log_state.dart';

class LogCubit extends Cubit<LogState> {
  final LogRepository _logRepository;
  final FileService _fileService;
  final DatabaseCubit _databaseCubit;

  // Track the last filter used to load logs
  Map<String, dynamic>? _lastFilter;

  LogCubit({
    required LogRepository repository,
    required FileService fileService,
    required DatabaseCubit databaseCubit,
  }) : _logRepository = repository,
       _fileService = fileService,
       _databaseCubit = databaseCubit,
       super(LogInitial());

  Future<void> loadLogsTimeSpan(
    DateTime start,
    DateTime end, {
    Function(bool, {dynamic data})? onComplete,
  }) async {
    _lastFilter = {'type': 'timeSpan', 'start': start, 'end': end};
    await _reload(onComplete: onComplete);
  }

  Future<void> loadLogs(
    int trainingId, {
    Function(bool, {dynamic data})? onComplete,
  }) async {
    _lastFilter = {'type': 'training', 'id': trainingId};
    await _reload(onComplete: onComplete);
  }

  Future<void> _reload({Function(bool, {dynamic data})? onComplete}) async {
    if (_lastFilter == null) return;

    try {
      emit(LogsLoading());
      List<Log> logs = [];

      if (_lastFilter!['type'] == 'timeSpan') {
        logs = await _logRepository.getLogsBetween(
          _lastFilter!['start'],
          _lastFilter!['end'],
        );
      } else if (_lastFilter!['type'] == 'training') {
        logs = await _logRepository.getLatestLogsForTraining(
          _lastFilter!['id'],
        );
      }

      emit(LogsLoaded(logs));
      onComplete?.call(true);
    } catch (e) {
      debugPrint(e.toString());
      onComplete?.call(false);
      emit(LogError('Failed to load logs'));
    }
  }

  Future<void> addLogs(
    List<Log> logs, {
    Function(bool, {dynamic data})? onComplete,
  }) async {
    var saved = false;
    try {
      emit(LogsLoading());
      final newLogs = await _logRepository.insertLogs(logs);
      saved = true;

      await _reload();
      await backupOrThrow(_fileService, _databaseCubit);
      onComplete?.call(true, data: newLogs);
    } catch (e) {
      if (saved) {
        final message = 'Log saved locally, but backup failed: $e';
        emit(LogError(message));
        onComplete?.call(false, data: {'saved': true, 'error': e.toString()});
      } else {
        onComplete?.call(false);
        emit(LogError('Failed to add logs: $e'));
      }
    }
  }

  Future<void> updateLog(
    Log log, {
    Function(bool, {dynamic data})? onComplete,
  }) async {
    var saved = false;
    try {
      emit(LogsLoading());
      await _logRepository.updateLog(log);
      saved = true;

      await _reload();
      await backupOrThrow(_fileService, _databaseCubit);
      onComplete?.call(true);
    } catch (e) {
      if (saved) {
        final message = 'Log saved locally, but backup failed: $e';
        emit(LogError(message));
        onComplete?.call(false, data: {'saved': true, 'error': e.toString()});
      } else {
        onComplete?.call(false);
        emit(LogError('Failed to update log: $e'));
      }
    }
  }

  Future<List<Set>> getLatestSetsForExerciseName(int exerciseNameId) async {
    try {
      return await _logRepository.getLatestSetsForExerciseName(exerciseNameId);
    } catch (e) {
      debugPrint('Failed to get latest sets for exercise $exerciseNameId: $e');
      return [];
    }
  }

  Future<List<RecentExercise>> getRecentExercises({int limit = 5}) async {
    try {
      return await _logRepository.getRecentExercises(limit: limit);
    } catch (e) {
      debugPrint('Failed to get recent exercises: $e');
      return [];
    }
  }

  Future<Map<int, String>> getExerciseNamesForExerciseIds(
    Iterable<int> exerciseIds,
  ) async {
    try {
      return await _logRepository.getExerciseNamesForExerciseIds(exerciseIds);
    } catch (e) {
      debugPrint('Failed to get exercise names: $e');
      return {};
    }
  }
}

extension LogProvider on LogCubit {
  static BlocProvider<LogCubit> get provider => BlocProvider<LogCubit>(
    create: (context) {
      final databaseCubit = context.read<DatabaseCubit>();
      if (databaseCubit.database == null) {
        throw StateError('Database not initialized');
      }
      return LogCubit(
        repository: LogRepository(databaseCubit.database!),
        fileService: FileService(),
        databaseCubit: databaseCubit,
      );
    },
  );
}
