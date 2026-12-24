import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_state.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/repositories/goal_repository.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class GoalCubit extends Cubit<GoalState> {
  final GoalRepository _goalRepository;
  final FileService _fileService;
  final DatabaseCubit _databaseCubit;

  GoalCubit(this._goalRepository, this._fileService, this._databaseCubit)
    : super(GoalsLoading());

  Future<void> loadGoals() async {
    emit(GoalsLoading());
    try {
      final goals = await _goalRepository.getGoals();
      emit(GoalsLoaded(goals));
    } catch (e) {
      emit(GoalError(e.toString()));
    }
  }

  Future<void> addGoal(Goal goal) async {
    var saved = false;
    try {
      await _goalRepository.insertGoal(goal);
      saved = true;
      await _backupDatabase();
      await loadGoals();
    } catch (e) {
      emit(
        GoalError(saved ? 'Goal saved, but backup failed: $e' : e.toString()),
      );
    }
  }

  Future<void> updateGoal(Goal goal) async {
    var saved = false;
    try {
      await _goalRepository.updateGoal(goal);
      saved = true;
      await _backupDatabase();
      await loadGoals();
    } catch (e) {
      emit(
        GoalError(saved ? 'Goal saved, but backup failed: $e' : e.toString()),
      );
    }
  }

  Future<void> deleteGoal(int id) async {
    var saved = false;
    try {
      await _goalRepository.deleteGoal(id);
      saved = true;
      await _backupDatabase();
      await loadGoals();
    } catch (e) {
      emit(
        GoalError(saved ? 'Goal saved, but backup failed: $e' : e.toString()),
      );
    }
  }

  Future<void> _backupDatabase() async {
    final backedUp = await _fileService.backupDatabase(
      await _databaseCubit.databasePath,
    );
    if (!backedUp) throw StateError('Backup storage is unavailable');
  }
}
