import 'dart:io';

import 'package:fitsanny/bloc/database/database_create_queries.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/repositories/training_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Historical schemas, as shipped before the later upgrade steps.
const _trainingV1 = '''
CREATE TABLE training(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT)''';
const _trainingExercisesV5 = '''
CREATE TABLE training_exercises(
  training_id INTEGER,
  exercise_id INTEGER,
  FOREIGN KEY(training_id) REFERENCES training(id) ON DELETE CASCADE,
  FOREIGN KEY(exercise_id) REFERENCES exercise(id)
)''';
const _logV6 = '''
CREATE TABLE log(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  training_id INTEGER,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY(training_id) REFERENCES training(id) ON DELETE CASCADE
)''';
const _setsV4 = '''
CREATE TABLE sets(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  exercise_id INTEGER,
  log_id INTEGER,
  reps INTEGER,
  kgs REAL,
  FOREIGN KEY(exercise_id) REFERENCES exercise(id),
  FOREIGN KEY(log_id) REFERENCES log(id)
)''';
const _goalV3 = '''
CREATE TABLE goal(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  exercise_id INTEGER,
  reps INTEGER,
  kgs REAL,
  FOREIGN KEY(exercise_id) REFERENCES exercise(id)
)''';

void main() {
  late Directory directory;
  Database? database;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('fitsanny_upgrade');
  });

  tearDown(() async {
    await database?.close();
    await directory.delete(recursive: true);
  });

  /// Writes a database file at [version], then reopens it as the app does.
  Future<Database> upgradeFrom(
    int version,
    List<String> schema,
    Map<String, Map<String, Object?>> rows,
  ) async {
    final path = join(directory.path, 'fitsanny.db');
    final old = await openDatabase(
      path,
      version: version,
      onCreate: (db, _) async {
        for (final query in schema) {
          await db.execute(query);
        }
        for (final row in rows.entries) {
          await db.insert(row.key, row.value);
        }
      },
    );
    await old.close();

    return database = await openDatabase(
      path,
      version: DatabaseCubit.version,
      onUpgrade: upgradeDatabase,
    );
  }

  Future<List<Object?>> columns(Database db, String table) async => [
    for (final column in await db.rawQuery('PRAGMA table_info($table)'))
      column['name'],
  ];

  // The exercise ID differs from its name ID so that goal remapping is visible.
  final rows = <String, Map<String, Object?>>{
    'exercise_name': {'id': 1, 'name': 'Squat'},
    'exercise': {'id': 50, 'exercise_name_id': 1, 'reps': 5, 'kgs': 100.0},
    'training': {'id': 2, 'title': 'Legs'},
    'training_exercises': {'training_id': 2, 'exercise_id': 50},
    'log': {'id': 3, 'training_id': 2},
    'sets': {'id': 4, 'exercise_id': 50, 'log_id': 3, 'reps': 5, 'kgs': 100.0},
  };

  Future<void> expectCurrentSchema(Database db) async {
    expect(await db.getVersion(), 7);
    expect(
      (await db.rawQuery('PRAGMA foreign_key_list(log)')).single['on_delete'],
      'SET NULL',
    );
    expect(await columns(db, 'training'), contains('description'));
    expect(await columns(db, 'goal'), contains('target_type'));
    expect(
      await columns(db, 'training_exercises'),
      containsAll(['position', 'planned_sets']),
    );
    for (final entry in rows.entries) {
      final row = (await db.query(entry.key)).first;
      for (final value in entry.value.entries) {
        expect(row[value.key], value.value, reason: '${entry.key} row');
      }
    }
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  }

  test('upgrades a version 1 database and keeps its rows', () async {
    final db = await upgradeFrom(1, [
      createExerciseNameTableQuery,
      createExerciseTableQuery,
      _trainingV1,
      _trainingExercisesV5,
      _logV6,
      _setsV4,
    ], rows);

    await expectCurrentSchema(db);
    expect(await db.query('goal'), isEmpty);
  });

  test('upgrades a version 3 database and keeps its goal', () async {
    final db = await upgradeFrom(
      3,
      [
        createExerciseNameTableQuery,
        createExerciseTableQuery,
        createTrainingTableQuery,
        _trainingExercisesV5,
        _logV6,
        _setsV4,
        _goalV3,
      ],
      {
        ...rows,
        'goal': {'id': 7, 'exercise_id': 50, 'reps': 8, 'kgs': 120.0},
      },
    );

    await expectCurrentSchema(db);
    final goal = (await db.query('goal')).single;
    expect(goal['id'], 7);
    expect(goal['exercise_id'], 1);
    expect(goal['target_type'], 'weight');
  });

  test('upgrades a version 5 database and keeps its rows', () async {
    final db = await upgradeFrom(
      5,
      [
        createExerciseNameTableQuery,
        createExerciseTableQuery,
        createTrainingTableQuery,
        _trainingExercisesV5,
        _logV6,
        createSetTableQuery,
        createGoalTableQuery,
      ],
      {
        ...rows,
        'goal': {'id': 7, 'exercise_id': 1, 'target_type': 'reps'},
      },
    );

    await expectCurrentSchema(db);
    expect((await db.query('goal')).single['target_type'], 'reps');
    final association = (await db.query('training_exercises')).single;
    expect(association['position'], 0);
    expect(association['planned_sets'], 3);
  });

  test('upgrades a version 6 database and keeps its log history', () async {
    final db = await upgradeFrom(6, [
      createExerciseNameTableQuery,
      createExerciseTableQuery,
      createTrainingTableQuery,
      createTrainingExercisesTableQuery,
      _logV6,
      createSetTableQuery,
      createGoalTableQuery,
      // Log 9 was deleted, and log 8 points at a routine that is gone.
      "INSERT INTO log (id, training_id, created_at) VALUES (8, 99, '2026-01-02')",
      'INSERT INTO log (id, training_id) VALUES (9, 2)',
      'DELETE FROM log WHERE id = 9',
    ], rows);

    await expectCurrentSchema(db);
    expect(
      (await db.query(
        'log',
        orderBy: 'id',
      )).map((row) => [row['id'], row['training_id']]),
      [
        [3, 2],
        [8, null],
      ],
    );
    expect(
      (await db.query('log', where: 'id = 8')).single['created_at'],
      '2026-01-02',
    );
    // Ids of deleted logs are not reused.
    expect(await db.insert('log', {'training_id': 2}), 10);

    // The upgraded schema no longer deletes history with its routine.
    await db.execute('PRAGMA foreign_keys = ON');
    expect(await TrainingRepository(db).deleteTraining(2), isTrue);
    expect(
      (await db.query('log', where: 'id = 3')).single['training_id'],
      isNull,
    );
    expect(await db.query('sets'), hasLength(1));
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });

  test('refuses to rebuild log while foreign keys are on', () async {
    final db = database = await openDatabase(inMemoryDatabasePath);
    await db.execute('PRAGMA foreign_keys = ON');

    await expectLater(migrateDatabaseToVersion7(db), throwsStateError);
  });
}
