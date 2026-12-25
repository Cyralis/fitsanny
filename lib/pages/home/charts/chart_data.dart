import 'package:equatable/equatable.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/model/set.dart';

class ChartData extends Equatable {
  final Goal goal;
  final Set? latestSet;

  /// The latest set logged 30 days ago or earlier, to show the change against.
  final Set? previousSet;
  final String exerciseName;

  const ChartData({
    required this.goal,
    this.latestSet,
    this.previousSet,
    required this.exerciseName,
  });

  @override
  List<Object?> get props => [goal, latestSet, previousSet, exerciseName];
}
