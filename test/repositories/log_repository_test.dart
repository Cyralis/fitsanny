import 'package:fitsanny/bloc/database/database_create_queries.dart';
import 'package:fitsanny/model/log.dart';
import 'package:fitsanny/model/set.dart';
import 'package:fitsanny/repositories/log_repository.dart';
import 'package:fitsanny/utils/database_constants.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database database;
  late LogRepository logRepository;

  setUpAll(() {
    // Initialize FFI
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
    logRepository = LogRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<int> insertLogWithSet(String createdAt) async {
    final trainingId = await database.insert(
      getDatabaseTable(DatabaseTablesEnum.training),
      {'title': 'Range test'},
    );
    final exerciseId = await database.insert(
      getDatabaseTable(DatabaseTablesEnum.exercise),
      {'reps': 0, 'kgs': 0.0},
    );
    final logId = await database.insert(
      getDatabaseTable(DatabaseTablesEnum.log),
      {'training_id': trainingId, 'created_at': createdAt},
    );
    await database.insert(getDatabaseTable(DatabaseTablesEnum.set), {
      'exercise_id': exerciseId,
      'log_id': logId,
      'reps': 1,
      'kgs': 1.0,
    });
    return logId;
  }

  test('getLogsBetween includes a log at the inclusive end boundary', () async {
    final endLogId = await insertLogWithSet('2024-06-30T23:59:59.000');

    final logs = await logRepository.getLogsBetween(
      DateTime(2024, 6, 1),
      DateTime(2024, 6, 30, 23, 59, 59),
    );

    expect(logs.map((log) => log.id), contains(endLogId));
  });

  test(
    'getLogsBetween excludes logs before the inclusive start boundary',
    () async {
      final startLogId = await insertLogWithSet('2024-06-01 00:00:00');
      final beforeStartLogId = await insertLogWithSet('2024-05-31 23:59:59');

      final logs = await logRepository.getLogsBetween(
        DateTime(2024, 6, 1),
        DateTime(2024, 6, 30, 23, 59, 59),
      );

      expect(logs.map((log) => log.id), contains(startLogId));
      expect(logs.map((log) => log.id), isNot(contains(beforeStartLogId)));
    },
  );

  test('getLogsBetween returns every log with all its sets', () async {
    for (var day = 1; day <= 6; day++) {
      final logId = await insertLogWithSet('2024-06-0$day 18:00:00');
      for (var reps = 2; reps <= 3; reps++) {
        await database.insert(getDatabaseTable(DatabaseTablesEnum.set), {
          'exercise_id': 1,
          'log_id': logId,
          'reps': reps,
          'kgs': 1.0,
        });
      }
    }

    final logs = await logRepository.getLogsBetween(
      DateTime(2024, 6, 1),
      DateTime(2024, 6, 30),
    );

    expect(logs, hasLength(6));
    for (final log in logs) {
      expect(log.sets.map((set) => set.reps), [1, 2, 3]);
    }
  });

  test('updateLog keeps the log visible to date queries', () async {
    final logId = await insertLogWithSet('2024-06-10T10:00:00');
    final existing = (await logRepository.getLogsBetween(
      DateTime(2024, 6, 1),
      DateTime(2024, 6, 30),
    )).single;

    await logRepository.updateLog(existing.copyWith(sets: existing.sets));

    final logs = await logRepository.getLogsBetween(
      DateTime(2024, 6, 1),
      DateTime(2024, 6, 30),
    );
    expect(logs.map((log) => log.id), [logId]);
    expect(logs.single.createdAt, DateTime(2024, 6, 10, 10));
  });

  test(
    'updateLog never writes NULL created_at for a legacy NULL row',
    () async {
      final trainingId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.training),
        {'title': 'Legacy'},
      );
      final logId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.log),
        {'training_id': trainingId, 'created_at': null},
      );
      final before = DateTime.now();

      await logRepository.updateLog(
        Log(
          id: logId,
          trainingId: trainingId,
          sets: const [],
          createdAt: before,
        ),
      );

      final row = (await database.query(
        getDatabaseTable(DatabaseTablesEnum.log),
        where: 'id = ?',
        whereArgs: [logId],
      )).single;
      expect(row['created_at'], isNotNull);
      final logs = await logRepository.getLogsForDay(before);
      expect(logs.map((log) => log.id), [logId]);
    },
  );

  test(
    'getLatestSetForExercise returns set correctly linked via ExerciseName',
    () async {
      // 1. Insert ExerciseName "Bench Press" (ID: 1)
      final exerciseNameId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.exerciseName),
        {'name': 'Bench Press'},
      );

      // 2. Insert Exercise (ID: 10) linked to "Bench Press"
      final exerciseId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.exercise),
        {'exercise_name_id': exerciseNameId, 'reps': 0, 'kgs': 0.0},
      );

      // 3. Insert Training (ID: 100)
      final trainingId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.training),
        {'title': 'Chest Day'},
      );

      // 4. Insert Log (ID: 1000)
      final logId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.log),
        {
          'training_id': trainingId,
          'created_at': DateTime.now().toIso8601String(),
        },
      );

      // 5. Insert Set (ID: 500) linked to Log and Exercise
      final setId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.set),
        {'exercise_id': exerciseId, 'log_id': logId, 'reps': 10, 'kgs': 100.0},
      );

      // 6. Call getLatestSetForExercise with exerciseNameId (1)
      final result = await logRepository.getLatestSetForExercise(
        exerciseNameId,
      );

      // 7. Verify
      expect(result, isNotNull);
      expect(result!.id, setId);
      expect(result.reps, 10);
      expect(result.kgs, 100.0);
    },
  );

  test('getLatestSetForExercise returns null if no match', () async {
    final result = await logRepository.getLatestSetForExercise(999);
    expect(result, isNull);
  });

  test(
    'latest exercise history returns all sets from its latest workout',
    () async {
      final exerciseNameId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.exerciseName),
        {'name': 'Bench Press'},
      );
      final oldExerciseId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.exercise),
        {'exercise_name_id': exerciseNameId, 'reps': 0, 'kgs': 0.0},
      );
      final newExerciseId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.exercise),
        {'exercise_name_id': exerciseNameId, 'reps': 0, 'kgs': 0.0},
      );
      final oldTrainingId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.training),
        {'title': 'Old routine'},
      );
      final newTrainingId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.training),
        {'title': 'New routine'},
      );
      final oldLogId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.log),
        {'training_id': oldTrainingId, 'created_at': '2024-06-01T10:00:00'},
      );
      await database.insert(getDatabaseTable(DatabaseTablesEnum.set), {
        'exercise_id': oldExerciseId,
        'log_id': oldLogId,
        'reps': 10,
        'kgs': 50.0,
      });
      final newLogId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.log),
        {'training_id': newTrainingId, 'created_at': '2024-06-02T10:00:00'},
      );
      await database.insert(getDatabaseTable(DatabaseTablesEnum.set), {
        'exercise_id': newExerciseId,
        'log_id': newLogId,
        'reps': 8,
        'kgs': 60.0,
      });
      await database.insert(getDatabaseTable(DatabaseTablesEnum.set), {
        'exercise_id': newExerciseId,
        'log_id': newLogId,
        'reps': 6,
        'kgs': 55.0,
      });

      final latestSets = await logRepository.getLatestSetsForExerciseName(
        exerciseNameId,
      );

      expect(latestSets.map((set) => set.reps), [8, 6]);
      expect(latestSets.map((set) => set.kgs), [60.0, 55.0]);
      expect(latestSets.every((set) => set.logId == newLogId), isTrue);
    },
  );

  test(
    'calendar summaries aggregate workouts and volume by local day',
    () async {
      final exerciseNameId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.exerciseName),
        {'name': 'Squat'},
      );
      final exerciseId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.exercise),
        {'exercise_name_id': exerciseNameId, 'reps': 0, 'kgs': 0.0},
      );
      final trainingId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.training),
        {'title': 'Legs'},
      );
      final firstLogId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.log),
        {'training_id': trainingId, 'created_at': '2024-06-01T09:00:00'},
      );
      await database.insert(getDatabaseTable(DatabaseTablesEnum.set), {
        'exercise_id': exerciseId,
        'log_id': firstLogId,
        'reps': 10,
        'kgs': 100.0,
      });
      await database.insert(getDatabaseTable(DatabaseTablesEnum.set), {
        'exercise_id': exerciseId,
        'log_id': firstLogId,
        'reps': 5,
        'kgs': 50.0,
      });
      final emptyLogId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.log),
        {'training_id': trainingId, 'created_at': '2024-06-01 17:00:00'},
      );
      final secondDayLogId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.log),
        {'training_id': trainingId, 'created_at': '2024-06-02T10:00:00'},
      );
      await database.insert(getDatabaseTable(DatabaseTablesEnum.set), {
        'exercise_id': exerciseId,
        'log_id': secondDayLogId,
        'reps': 4,
        'kgs': 75.0,
      });

      final summaries = await logRepository.getDailyWorkoutSummaries(
        DateTime(2024, 6, 1),
        DateTime(2024, 6, 30, 23, 59, 59),
      );

      expect(summaries.map((summary) => summary.date.day), [1, 2]);
      expect(summaries.map((summary) => summary.workoutCount), [2, 1]);
      expect(summaries.first.volume, 1250.0);
      expect(summaries.last.volume, 300.0);

      final dayLogs = await logRepository.getLogsForDay(DateTime(2024, 6, 1));
      expect(
        dayLogs.map((log) => log.id),
        containsAll([firstLogId, emptyLogId]),
      );
      expect(dayLogs.singleWhere((log) => log.id == emptyLogId).sets, isEmpty);
    },
  );

  test(
    'exercise performance points are ordered and summarize each day',
    () async {
      final exerciseNameId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.exerciseName),
        {'name': 'Deadlift'},
      );
      final exerciseId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.exercise),
        {'exercise_name_id': exerciseNameId, 'reps': 0, 'kgs': 0.0},
      );
      final trainingId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.training),
        {'title': 'Pull'},
      );
      for (final entry in [
        ('2024-06-02T10:00:00', 5, 80.0),
        ('2024-06-01T10:00:00', 8, 60.0),
      ]) {
        final logId = await database.insert(
          getDatabaseTable(DatabaseTablesEnum.log),
          {'training_id': trainingId, 'created_at': entry.$1},
        );
        await database.insert(getDatabaseTable(DatabaseTablesEnum.set), {
          'exercise_id': exerciseId,
          'log_id': logId,
          'reps': entry.$2,
          'kgs': entry.$3,
        });
      }

      final points = await logRepository.getExercisePerformance(exerciseNameId);

      expect(points.map((point) => point.date.day), [1, 2]);
      expect(points.map((point) => point.topWeight), [60.0, 80.0]);
      expect(points.map((point) => point.volume), [480.0, 400.0]);
    },
  );

  test(
    'getRecentLoggedSets returns the last set of each log, newest first',
    () async {
      final benchId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.exerciseName),
        {'name': 'Bench Press'},
      );
      final squatId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.exerciseName),
        {'name': 'Squat'},
      );
      final benchExercise = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.exercise),
        {'exercise_name_id': benchId, 'reps': 0, 'kgs': 0.0},
      );
      final squatExercise = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.exercise),
        {'exercise_name_id': squatId, 'reps': 0, 'kgs': 0.0},
      );
      final trainingId = await database.insert(
        getDatabaseTable(DatabaseTablesEnum.training),
        {'title': 'Push'},
      );
      // Oldest first. Each log has two bench sets; the second one counts.
      for (final entry in [
        ('2024-06-01T10:00:00', 55.0),
        ('2024-06-08T10:00:00', 57.5),
        ('2024-06-15T10:00:00', 60.0),
      ]) {
        final logId = await database.insert(
          getDatabaseTable(DatabaseTablesEnum.log),
          {'training_id': trainingId, 'created_at': entry.$1},
        );
        for (final kgs in [entry.$2 - 5, entry.$2]) {
          await database.insert(getDatabaseTable(DatabaseTablesEnum.set), {
            'exercise_id': benchExercise,
            'log_id': logId,
            'reps': 8,
            'kgs': kgs,
          });
        }
        // Another exercise logged after the bench sets must not count.
        await database.insert(getDatabaseTable(DatabaseTablesEnum.set), {
          'exercise_id': squatExercise,
          'log_id': logId,
          'reps': 5,
          'kgs': 100.0,
        });
      }

      final recent = await logRepository.getRecentLoggedSets(benchId);

      expect(recent.map((logged) => logged.set.kgs), [60.0, 57.5]);
      expect(recent.first.date, DateTime(2024, 6, 15, 10));
      expect(
        recent.first.set,
        (await logRepository.getLatestSetForExercise(benchId)),
      );

      final all = await logRepository.getRecentLoggedSets(benchId, limit: 5);
      expect(all.map((logged) => logged.set.kgs), [60.0, 57.5, 55.0]);
      expect(await logRepository.getRecentLoggedSets(9999), isEmpty);
    },
  );

  group('exercises added during a log', () {
    Future<int> insertTraining() => database.insert(
      getDatabaseTable(DatabaseTablesEnum.training),
      {'title': 'Push'},
    );

    Future<int> insertName(String name) => database.insert(
      getDatabaseTable(DatabaseTablesEnum.exerciseName),
      {'name': name},
    );

    test(
      'insertLogs gives an added exercise one row for all its sets',
      () async {
        final trainingId = await insertTraining();
        final dipsId = await insertName('Dips');

        final saved = await logRepository.insertLogs([
          Log(
            trainingId: trainingId,
            createdAt: DateTime(2026, 12, 20),
            sets: [
              Set(exerciseId: -dipsId, reps: 12, kgs: 0),
              Set(exerciseId: -dipsId, reps: 10, kgs: 0),
            ],
          ),
        ]);

        final exercises = await database.query(
          getDatabaseTable(DatabaseTablesEnum.exercise),
        );
        expect(exercises, hasLength(1));
        expect(exercises.single['exercise_name_id'], dipsId);
        expect(saved.single.sets.map((s) => s.exerciseId), [
          exercises.single['id'],
          exercises.single['id'],
        ]);
        // The training itself is not changed.
        expect(
          await database.query(
            getDatabaseTable(DatabaseTablesEnum.trainingExercise),
          ),
          isEmpty,
        );
      },
    );

    test('a log that fails to save leaves no exercise row', () async {
      final trainingId = await insertTraining();
      final dipsId = await insertName('Dips');

      await expectLater(
        logRepository.insertLogs([
          Log(
            trainingId: trainingId,
            createdAt: DateTime(2026, 12, 20),
            sets: [
              Set(exerciseId: -dipsId, reps: 12, kgs: 0),
              Set(exerciseId: -dipsId, reps: 10, kgs: 0),
            ],
          ),
          // Same id as the first log: the insert fails, the transaction ends.
          Log(
            trainingId: trainingId,
            id: 1,
            createdAt: DateTime(2026, 12, 20),
            sets: const [],
          ),
        ]),
        throwsA(anything),
      );

      expect(
        await database.query(getDatabaseTable(DatabaseTablesEnum.exercise)),
        isEmpty,
      );
    });

    test('updateLog keeps an added exercise by its row', () async {
      final trainingId = await insertTraining();
      final dipsId = await insertName('Dips');
      final saved = await logRepository.insertLogs([
        Log(
          trainingId: trainingId,
          createdAt: DateTime(2026, 12, 20),
          sets: [Set(exerciseId: -dipsId, reps: 12, kgs: 0)],
        ),
      ]);
      final rowId = saved.single.sets.single.exerciseId;

      await logRepository.updateLog(
        saved.single.copyWith(sets: [Set(exerciseId: rowId, reps: 11, kgs: 0)]),
      );

      expect(
        await database.query(getDatabaseTable(DatabaseTablesEnum.exercise)),
        hasLength(1),
      );
      expect(await logRepository.getExerciseNamesForExerciseIds([rowId, 999]), {
        rowId: 'Dips',
      });
    });

    test(
      'getRecentExercises lists the newest first with their last set',
      () async {
        final trainingId = await insertTraining();
        final benchId = await insertName('Bench press');
        final dipsId = await insertName('Dips');
        final rowId = await database.insert(
          getDatabaseTable(DatabaseTablesEnum.exercise),
          {'exercise_name_id': benchId, 'reps': 8, 'kgs': 60.0},
        );
        final dipsRowId = await database.insert(
          getDatabaseTable(DatabaseTablesEnum.exercise),
          {'exercise_name_id': dipsId, 'reps': 12, 'kgs': 0.0},
        );
        Future<void> addLog(
          String at,
          int exercise,
          List<(int, double)> sets,
        ) async {
          final logId = await database.insert(
            getDatabaseTable(DatabaseTablesEnum.log),
            {'training_id': trainingId, 'created_at': at},
          );
          for (final (reps, kgs) in sets) {
            await database.insert(getDatabaseTable(DatabaseTablesEnum.set), {
              'exercise_id': exercise,
              'log_id': logId,
              'reps': reps,
              'kgs': kgs,
            });
          }
        }

        await addLog('2026-12-10T10:00:00', rowId, [(8, 55.0)]);
        await addLog('2026-12-15T10:00:00', dipsRowId, [(12, 0.0), (10, 0.0)]);
        await addLog('2026-12-22T10:00:00', rowId, [(8, 60.0), (7, 62.5)]);

        final recent = await logRepository.getRecentExercises();
        expect(recent.map((r) => r.name), ['Bench press', 'Dips']);
        expect(recent.first.lastReps, 7);
        expect(recent.first.lastKgs, 62.5);
        expect(recent.first.lastDate, DateTime(2026, 12, 22, 10));
        expect(recent.last.lastReps, 10);

        expect(await logRepository.getRecentExercises(limit: 1), hasLength(1));
      },
    );
  });
}
