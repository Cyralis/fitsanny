import 'package:equatable/equatable.dart';

class DailyWorkoutSummary extends Equatable {
  final DateTime date;
  final int workoutCount;
  final double volume;

  const DailyWorkoutSummary({
    required this.date,
    required this.workoutCount,
    required this.volume,
  });

  @override
  List<Object?> get props => [date, workoutCount, volume];
}

class ExercisePerformancePoint extends Equatable {
  final DateTime date;
  final double topWeight;
  final double volume;

  const ExercisePerformancePoint({
    required this.date,
    required this.topWeight,
    required this.volume,
  });

  @override
  List<Object?> get props => [date, topWeight, volume];
}
