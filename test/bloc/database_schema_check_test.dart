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
      version: 6,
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
}
