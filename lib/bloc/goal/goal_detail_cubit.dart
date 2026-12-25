import 'package:fitsanny/bloc/goal/goal_detail_state.dart';
import 'package:fitsanny/repositories/log_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class GoalDetailCubit extends Cubit<GoalDetailState> {
  final LogRepository _logRepository;

  GoalDetailCubit(this._logRepository) : super(GoalDetailLoading());

  Future<void> load(int exerciseNameId) async {
    emit(GoalDetailLoading());
    try {
      final sets = await _logRepository.getRecentLoggedSets(exerciseNameId);
      emit(
        GoalDetailLoaded(
          latest: sets.isNotEmpty ? sets[0] : null,
          previous: sets.length > 1 ? sets[1] : null,
        ),
      );
    } catch (e) {
      emit(GoalDetailError(e.toString()));
    }
  }
}
