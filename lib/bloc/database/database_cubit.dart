import 'dart:io';
import 'package:fitsanny/utils/database_constants.dart';
import 'package:equatable/equatable.dart';
import 'package:fitsanny/bloc/database/database_create_queries.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

part 'database_state.dart';

class DatabaseCubit extends Cubit<DatabaseState> {
  static const int version = 7;
  static const String _dbName = 'fitsanny.db';

  DatabaseCubit() : super(InitialDatabaseState());

  Database? database;

  Future<String> get databasePath async =>
      join(await getDatabasesPath(), _dbName);

  Future<void> initializeDatabase() async {
    final databasePath = join(await getDatabasesPath(), _dbName);

    var exists = await databaseExists(databasePath);

    if (!exists) {
      try {
        await Directory(dirname(databasePath)).create(recursive: true);
        final fileService = FileService();
        final hasBackup = await fileService.hasBackup();

        if (hasBackup && !await fileService.restoreDatabase(databasePath)) {
          emit(
            ErrorDatabaseState(
              'The existing backup could not be restored. It was left unchanged; grant storage access and retry.',
            ),
          );
          return;
        }
      } catch (e) {
        emit(
          ErrorDatabaseState(
            'Could not safely check or restore the existing backup. Grant storage access and retry. $e',
          ),
        );
        return;
      }
    }

    // Open database with version control - this will trigger onCreate or onUpgrade
    try {
      database = await openDatabase(
        databasePath,
        version: version,
        onCreate: (db, version) async {
          // Create all tables
          await db.execute(createExerciseNameTableQuery);
          await db.execute(createExerciseTableQuery);
          await db.execute(createTrainingTableQuery);
          await db.execute(createTrainingExercisesTableQuery);
          await db.execute(createLoggerTableQuery);
          await db.execute(createSetTableQuery);
          await db.execute(createGoalTableQuery);
        },
        onUpgrade: upgradeDatabase,
      );
    } catch (e) {
      emit(ErrorDatabaseState('Database initialization failed: $e'));
      return;
    }

    // Manual migration check - ensures schema is up to date even for restored backups
    try {
      await _ensureSchemaUpToDate();
    } catch (e) {
      emit(ErrorDatabaseState('Database schema update failed: $e'));
      return;
    }

    await database?.execute('PRAGMA foreign_keys = ON');

    await _insertDefaultExercises();

    debugPrint(
      '✅ [DatabaseCubit] Database initialization complete, emitting LoadedDatabaseState',
    );
    emit(LoadedDatabaseState(database!));
  }

  /// Manually check and update schema if needed
  /// This is necessary because restored backups might not trigger onUpgrade
  Future<void> _ensureSchemaUpToDate() async {
    // The only table added by a migration; checked before its columns.
    final tables = await database!.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='goal'",
    );

    if (tables.isEmpty) {
      debugPrint('⚠️ Missing goal table, creating it now...');
      await database!.execute(createGoalTableQuery);
    }

    // Every column added by a migration.
    const addedColumns = [
      (DatabaseTablesEnum.training, 'description', 'TEXT'),
      (DatabaseTablesEnum.goal, 'target_type', "TEXT DEFAULT 'weight'"),
      (
        DatabaseTablesEnum.trainingExercise,
        'position',
        'INTEGER NOT NULL DEFAULT 0',
      ),
      (
        DatabaseTablesEnum.trainingExercise,
        'planned_sets',
        'INTEGER NOT NULL DEFAULT 3',
      ),
    ];

    for (final (tableName, column, definition) in addedColumns) {
      final table = getDatabaseTable(tableName);
      final columns = await database!.rawQuery('PRAGMA table_info($table)');
      if (!columns.any((info) => info['name'] == column)) {
        debugPrint('⚠️ Missing $table.$column column, adding it now...');
        await database!.execute(
          'ALTER TABLE $table ADD COLUMN $column $definition',
        );
      }
    }

    // A restored or bundled file may carry a wrong version number.
    if (await _logCascadesFromTraining(database!)) {
      debugPrint('⚠️ log still cascades from training, migrating it now...');
      await database!.transaction(migrateDatabaseToVersion7);
    }
  }

  Future<void> closeDatabase() async {
    await database?.close();
    emit(ClosedDatabaseState());
  }

  Future<void> loadDatabase() async {
    if (database != null) {
      emit(LoadedDatabaseState(database!));
    } else {
      emit(ErrorDatabaseState('Database not initialized'));
    }
  }

  Future<void> _insertDefaultExercises() => insertDefaultExercises(database!);
}

/// The `onUpgrade` callback of the app database, top-level so tests can run it.
Future<void> upgradeDatabase(
  Database db,
  int oldVersion,
  int newVersion,
) async {
  debugPrint(
    '🔄 [DatabaseCubit] Upgrading database from version $oldVersion to $newVersion',
  );

  // Version 2: Add description column to training table
  if (oldVersion < 2) {
    debugPrint(
      '🟠 [DatabaseCubit] Upgrading to version 2: adding description column',
    );
    // Check if column exists before adding
    final trainingColumns = await db.rawQuery('PRAGMA table_info(training)');
    final hasDescription = trainingColumns.any(
      (col) => col['name'] == 'description',
    );

    if (!hasDescription) {
      await db.execute(
        'ALTER TABLE ${getDatabaseTable(DatabaseTablesEnum.training)} ADD COLUMN description TEXT',
      );
    } else {
      debugPrint(
        '🟠 [DatabaseCubit] Description column already exists, skipping',
      );
    }
  }

  // Version 3: Create goal table
  if (oldVersion < 3) {
    debugPrint(
      '🟠 [DatabaseCubit] Upgrading to version 3: creating goal table',
    );
    // Check if table exists before creating
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='goal'",
    );

    if (tables.isEmpty) {
      await db.execute(createGoalTableQuery);
    } else {}
  }

  // Version 4: Add target_type column to goal table
  if (oldVersion < 4) {
    debugPrint(
      '🟠 [DatabaseCubit] Upgrading to version 4: adding target_type column',
    );
    // Check if column exists before adding
    final goalColumns = await db.rawQuery('PRAGMA table_info(goal)');
    final hasTargetType = goalColumns.any(
      (col) => col['name'] == 'target_type',
    );

    if (!hasTargetType) {
      await db.execute(
        "ALTER TABLE ${getDatabaseTable(DatabaseTablesEnum.goal)} ADD COLUMN target_type TEXT DEFAULT 'weight'",
      );
    } else {
      debugPrint(
        '🟠 [DatabaseCubit] target_type column already exists, skipping',
      );
    }
  }

  // Version 5: goals use exercise-name IDs and log sets cascade on delete.
  if (oldVersion < 5) {
    await migrateDatabaseToVersion5(db);
  }

  // Version 6: persist order and planned set count per routine exercise.
  if (oldVersion < 6) {
    await migrateDatabaseToVersion6(db);
  }

  // Version 7: deleting a routine keeps its log history.
  if (oldVersion < 7) {
    await migrateDatabaseToVersion7(db);
  }
}

Future<void> insertDefaultExercises(Database db) async {
  await db.transaction((txn) async {
    for (final name in baseExercises) {
      await txn.insert(
        getDatabaseTable(DatabaseTablesEnum.exerciseName),
        {'name': name},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    final existingNames = await txn.query(
      getDatabaseTable(DatabaseTablesEnum.exerciseName),
    );
    for (final exerciseName in existingNames) {
      final id = exerciseName['id'];
      await txn.rawInsert(
        'INSERT INTO exercise (exercise_name_id, reps, kgs) '
        'SELECT ?, 0, 0.0 WHERE NOT EXISTS '
        '(SELECT 1 FROM exercise WHERE exercise_name_id = ?)',
        [id, id],
      );
    }
  });
}

Future<void> migrateDatabaseToVersion5(DatabaseExecutor db) async {
  final unmappableGoals = await db.rawQuery('''
    SELECT COUNT(*) AS count
    FROM goal g
    WHERE NOT EXISTS (SELECT 1 FROM exercise_name n WHERE n.id = g.exercise_id)
      AND NOT EXISTS (
        SELECT 1 FROM exercise e
        JOIN exercise_name n ON n.id = e.exercise_name_id
        WHERE e.id = g.exercise_id
      )
  ''');
  if (Sqflite.firstIntValue(unmappableGoals) != 0) {
    throw StateError('Cannot safely map one or more existing goals');
  }

  await db.execute('''
    CREATE TABLE goal_v5(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      exercise_id INTEGER,
      reps INTEGER,
      kgs REAL,
      target_type TEXT,
      FOREIGN KEY(exercise_id) REFERENCES exercise_name(id)
    )
  ''');
  await db.execute('''
    INSERT INTO goal_v5 (id, exercise_id, reps, kgs, target_type)
    SELECT g.id,
      CASE WHEN EXISTS (
        SELECT 1 FROM exercise_name n WHERE n.id = g.exercise_id
      ) THEN g.exercise_id ELSE e.exercise_name_id END,
      g.reps, g.kgs, g.target_type
    FROM goal g
    LEFT JOIN exercise e ON e.id = g.exercise_id
  ''');
  await db.execute('DROP TABLE goal');
  await db.execute('ALTER TABLE goal_v5 RENAME TO goal');

  await db.execute('''
    CREATE TABLE sets_v5(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      exercise_id INTEGER,
      log_id INTEGER,
      reps INTEGER,
      kgs REAL,
      FOREIGN KEY(exercise_id) REFERENCES exercise(id),
      FOREIGN KEY(log_id) REFERENCES log(id) ON DELETE CASCADE
    )
  ''');
  await db.execute('''
    INSERT INTO sets_v5 (id, exercise_id, log_id, reps, kgs)
    SELECT id, exercise_id, log_id, reps, kgs FROM sets
  ''');
  await db.execute('DROP TABLE sets');
  await db.execute('ALTER TABLE sets_v5 RENAME TO sets');
}

Future<void> migrateDatabaseToVersion6(DatabaseExecutor db) async {
  final columns = await db.rawQuery('PRAGMA table_info(training_exercises)');
  if (!columns.any((column) => column['name'] == 'position')) {
    await db.execute(
      'ALTER TABLE training_exercises ADD COLUMN position INTEGER NOT NULL DEFAULT 0',
    );
  }
  if (!columns.any((column) => column['name'] == 'planned_sets')) {
    await db.execute(
      'ALTER TABLE training_exercises ADD COLUMN planned_sets INTEGER NOT NULL DEFAULT 3',
    );
  }

  final associations = await db.rawQuery('''
    SELECT rowid AS association_rowid, training_id
    FROM training_exercises
    ORDER BY training_id, rowid
  ''');
  final positionsByTraining = <int?, int>{};
  final table = getDatabaseTable(DatabaseTablesEnum.trainingExercise);
  for (final association in associations) {
    final trainingId = association['training_id'] as int?;
    final position = positionsByTraining[trainingId] ?? 0;
    await db.update(
      table,
      {'position': position},
      where: 'rowid = ?',
      whereArgs: [association['association_rowid']],
    );
    positionsByTraining[trainingId] = position + 1;
  }
}

Future<bool> _logCascadesFromTraining(DatabaseExecutor db) async {
  final foreignKeys = await db.rawQuery('PRAGMA foreign_key_list(log)');
  return foreignKeys.any(
    (key) => key['from'] == 'training_id' && key['on_delete'] == 'CASCADE',
  );
}

/// Rebuilds `log` so that deleting a routine sets `training_id` to NULL
/// instead of deleting the log and, through `sets`, its sets.
///
/// Must run with foreign keys off (the default until the cubit enables them
/// after opening): replacing `log` with them on would cascade into `sets`.
Future<void> migrateDatabaseToVersion7(DatabaseExecutor db) async {
  final foreignKeys = Sqflite.firstIntValue(
    await db.rawQuery('PRAGMA foreign_keys'),
  );
  if (foreignKeys == 1) {
    throw StateError('Cannot rebuild log while foreign keys are enabled');
  }
  if (!await _logCascadesFromTraining(db)) return;

  final sequence = await db.rawQuery(
    "SELECT seq FROM sqlite_sequence WHERE name = 'log'",
  );
  await db.execute('''
    CREATE TABLE log_v7(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      training_id INTEGER,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY(training_id) REFERENCES training(id) ON DELETE SET NULL
    )
  ''');
  // A training_id with no routine left can only be detached history.
  await db.execute('''
    INSERT INTO log_v7 (id, training_id, created_at)
    SELECT l.id, t.id, l.created_at
    FROM log l
    LEFT JOIN training t ON t.id = l.training_id
  ''');
  await db.execute('DROP TABLE log');
  await db.execute('ALTER TABLE log_v7 RENAME TO log');
  if (sequence.isNotEmpty) {
    // Keep ids of deleted logs from being reused.
    await db.execute(
      "UPDATE sqlite_sequence SET seq = MAX(seq, ?) WHERE name = 'log'",
      [sequence.first['seq']],
    );
  }
}

extension DatabaseProvider on DatabaseCubit {
  static BlocProvider<DatabaseCubit> get provider =>
      BlocProvider<DatabaseCubit>(create: (context) => DatabaseCubit());
}
