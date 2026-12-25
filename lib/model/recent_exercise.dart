import 'package:equatable/equatable.dart';

/// An exercise that was logged lately, with the last set Sanny logged for it.
class RecentExercise extends Equatable {
  final int exerciseNameId;
  final String name;
  final int lastReps;
  final double lastKgs;
  final DateTime? lastDate;

  const RecentExercise({
    required this.exerciseNameId,
    required this.name,
    required this.lastReps,
    required this.lastKgs,
    this.lastDate,
  });

  @override
  List<Object?> get props => [
    exerciseNameId,
    name,
    lastReps,
    lastKgs,
    lastDate,
  ];
}
