import 'package:equatable/equatable.dart';
import 'package:fitsanny/model/since_last_time.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/home/charts/chart_data.dart';

/// The training the Start log button on Home begins, and when it was last done.
class UpNext extends Equatable {
  const UpNext({required this.training, this.lastDone});

  final Training training;
  final DateTime? lastDone;

  @override
  List<Object?> get props => [training, lastDone];
}

abstract class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  const HomeLoaded({this.upNext, this.sinceLast, this.goals = const []});

  /// Null when there is no training yet.
  final UpNext? upNext;

  /// Null until a training has been logged twice.
  final SinceLastTime? sinceLast;
  final List<ChartData> goals;

  @override
  List<Object?> get props => [upNext, sinceLast, goals];
}

class HomeError extends HomeState {
  const HomeError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
