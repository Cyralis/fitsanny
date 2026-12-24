import 'package:fitsanny/bloc/database/database_create_queries.dart';
import 'package:fitsanny/pages/calendar/calendar_cubit.dart';
import 'package:fitsanny/repositories/exercise_name_repository.dart';
import 'package:fitsanny/repositories/log_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database database;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    database = await openDatabase(
      inMemoryDatabasePath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute(createExerciseNameTableQuery);
        await db.execute(createExerciseTableQuery);
        await db.execute(createTrainingTableQuery);
        await db.execute(createTrainingExercisesTableQuery);
        await db.execute(createLoggerTableQuery);
        await db.execute(createSetTableQuery);
        await db.execute(createGoalTableQuery);
      },
    );
    await database.execute('PRAGMA foreign_keys = ON');
  });

  tearDown(() async {
    await database.close();
  });

  test('loads monthly summaries and exercise progression', () async {
    final exerciseNameId = await database.insert('exercise_name', {
      'name': 'Squat',
    });
    final exerciseId = await database.insert('exercise', {
      'exercise_name_id': exerciseNameId,
      'reps': 5,
      'kgs': 20.0,
    });
    final trainingId = await database.insert('training', {
      'title': 'Leg Day',
      'description': null,
    });
    final today = DateTime.now();
    final firstDay = DateTime(today.year, today.month, 1, 8);
    final secondDay = DateTime(today.year, today.month, 2, 8);
    final firstLogId = await database.insert('log', {
      'training_id': trainingId,
      'created_at': firstDay.toIso8601String(),
    });
    await database.insert('sets', {
      'exercise_id': exerciseId,
      'log_id': firstLogId,
      'reps': 5,
      'kgs': 10.0,
    });
    final latestLogId = await database.insert('log', {
      'training_id': trainingId,
      'created_at': secondDay.toIso8601String(),
    });
    await database.insert('sets', {
      'exercise_id': exerciseId,
      'log_id': latestLogId,
      'reps': 5,
      'kgs': 20.0,
    });

    final cubit = CalendarCubit(
      logRepository: LogRepository(database),
      exerciseNameRepository: ExerciseNameRepository(database),
    );
    await cubit.load();

    final loaded = cubit.state as CalendarLoaded;
    expect(loaded.dailySummaries.map((day) => day.date.day), [1, 2]);
    expect(loaded.dailySummaries.map((day) => day.workoutCount), [1, 1]);
    expect(loaded.dailySummaries.map((day) => day.volume), [50.0, 100.0]);
    expect(loaded.selectedExerciseNameId, exerciseNameId);
    expect(loaded.allTimePerformance.map((point) => point.topWeight), [
      10.0,
      20.0,
    ]);
    expect(loaded.monthPerformance.map((point) => point.topWeight), [
      10.0,
      20.0,
    ]);

    await cubit.selectDay(secondDay);
    expect(
      (cubit.state as CalendarLoaded).selectedDayLogs.single.id,
      latestLogId,
    );

    await cubit.changeMonth(-1);
    final previousMonth = cubit.state as CalendarLoaded;
    expect(previousMonth.dailySummaries, isEmpty);
    expect(previousMonth.monthPerformance, isEmpty);
    expect(previousMonth.allTimePerformance, hasLength(2));

    await cubit.close();
  });
}
