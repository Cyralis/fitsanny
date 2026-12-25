import 'package:equatable/equatable.dart';

/// The latest log against the log before it for the same training.
/// A delta is null when there is nothing to compare with.
class SinceLastTime extends Equatable {
  const SinceLastTime({
    required this.trainingName,
    required this.date,
    required this.volume,
    required this.volumeDelta,
    required this.heaviestExerciseName,
    required this.heaviestKgs,
    required this.heaviestReps,
    required this.heaviestDelta,
  });

  final String? trainingName;
  final DateTime? date;

  /// Sum of kg × reps over the latest log.
  final double volume;
  final double? volumeDelta;

  /// The heaviest set of the latest log, and its change in kg against the
  /// heaviest set of the same exercise in the previous log.
  final String? heaviestExerciseName;
  final double heaviestKgs;
  final int heaviestReps;
  final double? heaviestDelta;

  @override
  List<Object?> get props => [
    trainingName,
    date,
    volume,
    volumeDelta,
    heaviestExerciseName,
    heaviestKgs,
    heaviestReps,
    heaviestDelta,
  ];
}
