import 'dart:io';

import 'package:fitsanny/bloc/database/database_create_queries.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory directory;
  late DatabaseCubit cubit;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('fitsanny_schema');
    await databaseFactory.setDatabasesPath(directory.path);
    cubit = DatabaseCubit();
  });

  tearDown(() async {
    await cubit.database?.close();
    await cubit.close();
    await directory.delete(recursive: true);
  });

  // Already at the current version, so only the schema check can repair it.
  Future<void> createDatabase(List<String> queries) async {
    final database = await openDatabase(
      join(directory.path, 'fitsanny.db'),
      version: DatabaseCubit.version,
      onCreate: (db, version) async {
        for (final query in queries) {
          await db.execute(query);
        }
      },
    );
    await database.close();
  }

  test('a failed schema fix emits ErrorDatabaseState', () async {
    // No training table, so adding its description column fails.
    await createDatabase([createExerciseNameTableQuery]);

    await cubit.initializeDatabase();

    expect(
      cubit.state,
      isA<ErrorDatabaseState>().having(
        (state) => state.message,
        'message',
        startsWith('Database schema update failed:'),
      ),
    );
  });

  test('a healthy database still loads', () async {
    await createDatabase([
      createExerciseNameTableQuery,
      createExerciseTableQuery,
      createTrainingTableQuery,
      createTrainingExercisesTableQuery,
      createLoggerTableQuery,
      createSetTableQuery,
      createGoalTableQuery,
    ]);

    await cubit.initializeDatabase();

    expect(cubit.state, isA<LoadedDatabaseState>());
  });

  test('a log that still cascades from its routine is migrated', () async {
    await createDatabase([
      createExerciseNameTableQuery,
      createExerciseTableQuery,
      createTrainingTableQuery,
      createTrainingExercisesTableQuery,
      'CREATE TABLE log(id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'training_id INTEGER, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, '
          'FOREIGN KEY(training_id) REFERENCES training(id) ON DELETE CASCADE)',
      createSetTableQuery,
      createGoalTableQuery,
      "INSERT INTO training (id, title) VALUES (1, 'Push')",
      'INSERT INTO log (id, training_id) VALUES (4, 1)',
      'INSERT INTO sets (id, log_id, reps, kgs) VALUES (5, 4, 5, 100.0)',
    ]);

    await cubit.initializeDatabase();

    expect(cubit.state, isA<LoadedDatabaseState>());
    final database = cubit.database!;
    await database.delete('training');
    expect((await database.query('log')).single['training_id'], isNull);
    expect(await database.query('sets'), hasLength(1));
  });

  test('missing migration columns are added and rows are kept', () async {
    await createDatabase([
      createExerciseNameTableQuery,
      createExerciseTableQuery,
      'CREATE TABLE training(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT)',
      'CREATE TABLE training_exercises(training_id INTEGER, exercise_id INTEGER)',
      createLoggerTableQuery,
      createSetTableQuery,
      'CREATE TABLE goal(id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'exercise_id INTEGER, reps INTEGER, kgs REAL)',
      "INSERT INTO training (id, title) VALUES (1, 'Push')",
      'INSERT INTO training_exercises VALUES (1, 7)',
      'INSERT INTO goal (id, reps, kgs) VALUES (1, 5, 100.0)',
    ]);

    await cubit.initializeDatabase();

    expect(cubit.state, isA<LoadedDatabaseState>());
    final database = cubit.database!;
    expect(await database.query('training'), [
      {'id': 1, 'title': 'Push', 'description': null},
    ]);
    expect(await database.query('training_exercises'), [
      {'training_id': 1, 'exercise_id': 7, 'position': 0, 'planned_sets': 3},
    ]);
    expect(await database.query('goal'), [
      {
        'id': 1,
        'exercise_id': null,
        'reps': 5,
        'kgs': 100.0,
        'target_type': 'weight',
      },
    ]);
  });
}
