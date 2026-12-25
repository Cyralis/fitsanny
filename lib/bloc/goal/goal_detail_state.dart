import 'package:equatable/equatable.dart';
import 'package:fitsanny/model/performance.dart';

abstract class GoalDetailState extends Equatable {
  const GoalDetailState();

  @override
  List<Object?> get props => [];
}

class GoalDetailLoading extends GoalDetailState {}

class GoalDetailLoaded extends GoalDetailState {
  /// The last set of the latest log, null when the exercise was never logged.
  final LoggedSet? latest;

  /// The last set of the log before that, null when there is none.
  final LoggedSet? previous;

  const GoalDetailLoaded({this.latest, this.previous});

  @override
  List<Object?> get props => [latest, previous];
}

class GoalDetailError extends GoalDetailState {
  final String message;

  const GoalDetailError(this.message);

  @override
  List<Object?> get props => [message];
}
