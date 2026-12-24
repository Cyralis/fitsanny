import 'package:equatable/equatable.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/log.dart';
import 'package:fitsanny/model/performance.dart';
import 'package:fitsanny/repositories/exercise_name_repository.dart';
import 'package:fitsanny/repositories/log_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class CalendarState extends Equatable {
  const CalendarState();

  @override
  List<Object?> get props => [];
}

class CalendarLoading extends CalendarState {}

class CalendarLoaded extends CalendarState {
  final DateTime month;
  final DateTime selectedDay;
  final List<DailyWorkoutSummary> dailySummaries;
  final List<Log> selectedDayLogs;
  final List<ExerciseName> exerciseNames;
  final int? selectedExerciseNameId;
  final List<ExercisePerformancePoint> monthPerformance;
  final List<ExercisePerformancePoint> allTimePerformance;

  const CalendarLoaded({
    required this.month,
    required this.selectedDay,
    required this.dailySummaries,
    required this.selectedDayLogs,
    required this.exerciseNames,
    required this.selectedExerciseNameId,
    required this.monthPerformance,
    required this.allTimePerformance,
  });

  @override
  List<Object?> get props => [
    month,
    selectedDay,
    dailySummaries,
    selectedDayLogs,
    exerciseNames,
    selectedExerciseNameId,
    monthPerformance,
    allTimePerformance,
  ];
}

class CalendarError extends CalendarState {
  final String message;

  const CalendarError(this.message);

  @override
  List<Object?> get props => [message];
}

class CalendarCubit extends Cubit<CalendarState> {
  CalendarCubit({
    required LogRepository logRepository,
    required ExerciseNameRepository exerciseNameRepository,
  }) : _logRepository = logRepository,
       _exerciseNameRepository = exerciseNameRepository,
       _month = _firstDayOfMonth(DateTime.now()),
       _selectedDay = _day(DateTime.now()),
       super(CalendarLoading());

  final LogRepository _logRepository;
  final ExerciseNameRepository _exerciseNameRepository;
  DateTime _month;
  DateTime _selectedDay;
  int? _selectedExerciseNameId;
  int _loadGeneration = 0;

  static DateTime _firstDayOfMonth(DateTime date) =>
      DateTime(date.year, date.month);

  static DateTime _day(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  Future<void> load() => _reload();

  Future<void> changeMonth(int monthDelta) async {
    _month = DateTime(_month.year, _month.month + monthDelta);
    if (_selectedDay.year != _month.year ||
        _selectedDay.month != _month.month) {
      _selectedDay = _month;
    }
    await _reload();
  }

  Future<void> selectDay(DateTime day) async {
    _selectedDay = _day(day);
    await _reload();
  }

  Future<void> selectExercise(int? exerciseNameId) async {
    _selectedExerciseNameId = exerciseNameId;
    await _reload();
  }

  Future<void> _reload() async {
    final generation = ++_loadGeneration;
    if (state is! CalendarLoading) emit(CalendarLoading());

    try {
      final start = _month;
      final end = DateTime(
        _month.year,
        _month.month + 1,
      ).subtract(const Duration(microseconds: 1));
      final dailySummaries = await _logRepository.getDailyWorkoutSummaries(
        start,
        end,
      );
      final selectedDayLogs = await _logRepository.getLogsForDay(_selectedDay);
      final exerciseNames = await _exerciseNameRepository.getExerciseNames();
      _selectedExerciseNameId ??= await _logRepository
          .getLatestLoggedExerciseNameId();

      var monthPerformance = <ExercisePerformancePoint>[];
      var allTimePerformance = <ExercisePerformancePoint>[];
      final exerciseNameId = _selectedExerciseNameId;
      if (exerciseNameId != null) {
        monthPerformance = await _logRepository.getExercisePerformance(
          exerciseNameId,
          start: start,
          end: end,
        );
        allTimePerformance = await _logRepository.getExercisePerformance(
          exerciseNameId,
        );
      }

      if (generation != _loadGeneration) return;
      emit(
        CalendarLoaded(
          month: _month,
          selectedDay: _selectedDay,
          dailySummaries: dailySummaries,
          selectedDayLogs: selectedDayLogs,
          exerciseNames: exerciseNames,
          selectedExerciseNameId: _selectedExerciseNameId,
          monthPerformance: monthPerformance,
          allTimePerformance: allTimePerformance,
        ),
      );
    } catch (error) {
      if (generation == _loadGeneration) emit(CalendarError(error.toString()));
    }
  }
}
