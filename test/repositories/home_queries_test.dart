import 'package:fitsanny/bloc/database/database_create_queries.dart';
import 'package:fitsanny/repositories/log_repository.dart';
import 'package:fitsanny/utils/database_constants.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database database;
  late LogRepository logRepository;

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
    logRepository = LogRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<int> addTraining(String title) => database.insert(
    getDatabaseTable(DatabaseTablesEnum.training),
    {'title': title},
  );

  Future<int> addExerciseName(String name) => database.insert(
    getDatabaseTable(DatabaseTablesEnum.exerciseName),
    {'name': name},
  );

  Future<int> addExercise(int exerciseNameId) => database.insert(
    getDatabaseTable(DatabaseTablesEnum.exercise),
    {'exercise_name_id': exerciseNameId, 'reps': 0, 'kgs': 0.0},
  );

  /// A log with one set per `(exerciseId, kgs, reps)` record.
  Future<int> addLog(
    int trainingId,
    String createdAt,
    List<(int, double, int)> sets,
  ) async {
    final logId = await database.insert(
      getDatabaseTable(DatabaseTablesEnum.log),
      {'training_id': trainingId, 'created_at': createdAt},
    );
    for (final (exerciseId, kgs, reps) in sets) {
      await database.insert(getDatabaseTable(DatabaseTablesEnum.set), {
        'exercise_id': exerciseId,
        'log_id': logId,
        'reps': reps,
        'kgs': kgs,
      });
    }
    return logId;
  }

  group('getLastDoneByTraining', () {
    test('returns the newest log date per training', () async {
      final push = await addTraining('Push day');
      final pull = await addTraining('Pull day');
      await addTraining('Leg day');
      await addLog(push, '2026-12-10T10:00:00.000', []);
      await addLog(push, '2026-12-18T10:00:00.000', []);
      await addLog(pull, '2026-12-22T10:00:00.000', []);

      final lastDone = await logRepository.getLastDoneByTraining();

      expect(lastDone, {
        push: DateTime(2026, 12, 18, 10),
        pull: DateTime(2026, 12, 22, 10),
      });
    });
  });

  group('getSinceLastTime', () {
    test('is null when nothing is logged', () async {
      expect(await logRepository.getSinceLastTime(), isNull);
    });

    test('has no deltas for the first log of a training', () async {
      final pull = await addTraining('Pull day');
      final row = await addExercise(await addExerciseName('Barbell row'));
      await addLog(pull, '2026-12-22T10:00:00.000', [(row, 70, 8)]);

      final result = await logRepository.getSinceLastTime();

      expect(result!.trainingName, 'Pull day');
      expect(result.date, DateTime(2026, 12, 22, 10));
      expect(result.volume, 560);
      expect(result.volumeDelta, isNull);
      expect(result.heaviestExerciseName, 'Barbell row');
      expect(result.heaviestKgs, 70);
      expect(result.heaviestReps, 8);
      expect(result.heaviestDelta, isNull);
    });

    test('compares with the previous log of the same training only', () async {
      final pull = await addTraining('Pull day');
      final push = await addTraining('Push day');
      final rowName = await addExerciseName('Barbell row');
      final row = await addExercise(rowName);
      // A second exercise row for the same name, as a different training has.
      final rowInOtherTraining = await addExercise(rowName);
      final bench = await addExercise(await addExerciseName('Bench press'));
      await addLog(pull, '2026-12-15T10:00:00.000', [
        (row, 67.5, 8),
        (row, 60, 8),
      ]);
      // Another training logged in between must not count as "last time".
      await addLog(push, '2026-12-18T10:00:00.000', [(bench, 100, 10)]);
      await addLog(pull, '2026-12-22T10:00:00.000', [
        (rowInOtherTraining, 70, 8),
        (rowInOtherTraining, 60, 8),
      ]);

      final result = await logRepository.getSinceLastTime();

      expect(result!.trainingName, 'Pull day');
      // 70*8 + 60*8 = 1040, previous 67.5*8 + 60*8 = 1020
      expect(result.volume, 1040);
      expect(result.volumeDelta, 20);
      expect(result.heaviestKgs, 70);
      expect(result.heaviestDelta, 2.5);
    });

    test(
      'has no heaviest delta when the exercise was not done before',
      () async {
        final pull = await addTraining('Pull day');
        final row = await addExercise(await addExerciseName('Barbell row'));
        final curl = await addExercise(await addExerciseName('Bicep curl'));
        await addLog(pull, '2026-12-15T10:00:00.000', [(row, 60, 8)]);
        await addLog(pull, '2026-12-22T10:00:00.000', [(curl, 80, 8)]);

        final result = await logRepository.getSinceLastTime();

        expect(result!.heaviestExerciseName, 'Bicep curl');
        expect(result.volumeDelta, 160);
        expect(result.heaviestDelta, isNull);
      },
    );
  });

  group('getLatestSetForExercise asOf', () {
    test('ignores logs after the given date', () async {
      final training = await addTraining('Push day');
      final nameId = await addExerciseName('Bench press');
      final exercise = await addExercise(nameId);
      await addLog(training, '2026-11-20T10:00:00.000', [(exercise, 57.5, 8)]);
      await addLog(training, '2026-12-20T10:00:00.000', [(exercise, 60, 8)]);

      final before = await logRepository.getLatestSetForExercise(
        nameId,
        asOf: DateTime(2026, 11, 25),
      );
      final now = await logRepository.getLatestSetForExercise(nameId);

      expect(before!.kgs, 57.5);
      expect(now!.kgs, 60);
      expect(
        await logRepository.getLatestSetForExercise(
          nameId,
          asOf: DateTime(2026, 10, 1),
        ),
        isNull,
      );
    });
  });
}
