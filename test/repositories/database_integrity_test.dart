import 'package:fitsanny/bloc/database/database_create_queries.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/repositories/goal_repository.dart';
import 'package:fitsanny/repositories/training_repository.dart';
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

  test('deleting a training keeps its logs and sets', () async {
    final exerciseNameId = await database.insert('exercise_name', {
      'name': 'Deadlift',
    });
    final exerciseId = await database.insert('exercise', {
      'exercise_name_id': exerciseNameId,
      'reps': 0,
      'kgs': 0.0,
    });
    final trainingId = await database.insert('training', {'title': 'Pull'});
    await database.insert('training_exercises', {
      'training_id': trainingId,
      'exercise_id': exerciseId,
    });
    final logId = await database.insert('log', {'training_id': trainingId});
    await database.insert('sets', {
      'exercise_id': exerciseId,
      'log_id': logId,
      'reps': 5,
      'kgs': 100.0,
    });

    expect(
      await TrainingRepository(database).deleteTraining(trainingId),
      isTrue,
    );
    expect(await database.query('training'), isEmpty);
    expect(await database.query('training_exercises'), isEmpty);
    expect((await database.query('log')).single['id'], logId);
    expect((await database.query('log')).single['training_id'], isNull);
    expect(await database.query('sets'), hasLength(1));
    expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });

  test('deleting a training keeps its logs with foreign keys off', () async {
    final trainingId = await database.insert('training', {'title': 'Pull'});
    final logId = await database.insert('log', {'training_id': trainingId});
    await database.execute('PRAGMA foreign_keys = OFF');

    await TrainingRepository(database).deleteTraining(trainingId);

    final log = (await database.query(
      'log',
      where: 'id = ?',
      whereArgs: [logId],
    )).single;
    expect(log['training_id'], isNull);
  });

  test(
    'training order and planned sets persist without deleting history',
    () async {
      final firstNameId = await database.insert('exercise_name', {
        'name': 'First Lift',
      });
      final secondNameId = await database.insert('exercise_name', {
        'name': 'Second Lift',
      });
      final repository = TrainingRepository(database);
      final training = await repository.insertTraining(
        Training(
          title: 'Order test',
          exercises: [
            Exercise(
              exerciseNameId: firstNameId,
              reps: 8,
              kgs: 40,
              plannedSets: 4,
            ),
            Exercise(
              exerciseNameId: secondNameId,
              reps: 10,
              kgs: 20,
              plannedSets: 2,
            ),
          ],
        ),
      );
      final loaded = await repository.getTraining(training.id!);

      expect(loaded!.exercises.map((exercise) => exercise.exerciseNameId), [
        firstNameId,
        secondNameId,
      ]);
      expect(loaded.exercises.map((exercise) => exercise.plannedSets), [4, 2]);

      final removedExerciseId = loaded.exercises.first.id!;
      final logId = await database.insert('log', {'training_id': training.id});
      await database.insert('sets', {
        'exercise_id': removedExerciseId,
        'log_id': logId,
        'reps': 8,
        'kgs': 40.0,
      });

      final reordered = loaded.copyWith(
        exercises: [loaded.exercises.last, loaded.exercises.first],
      );
      await repository.updateTraining(reordered);
      final reorderedTraining = await repository.getTraining(training.id!);
      expect(
        reorderedTraining!.exercises.map((exercise) => exercise.exerciseNameId),
        [secondNameId, firstNameId],
      );

      await repository.updateTraining(
        reorderedTraining.copyWith(
          exercises: [reorderedTraining.exercises.first],
        ),
      );
      final savedTraining = await repository.getTraining(training.id!);
      expect(savedTraining!.exercises, hasLength(1));
      expect(savedTraining.exercises.single.exerciseNameId, secondNameId);
      expect(
        await database.query(
          'exercise',
          where: 'id = ?',
          whereArgs: [removedExerciseId],
        ),
        hasLength(1),
      );
      expect(
        await database.query(
          'sets',
          where: 'exercise_id = ?',
          whereArgs: [removedExerciseId],
        ),
        hasLength(1),
      );
    },
  );

  test('editing a training removes only unreferenced exercise rows', () async {
    final nameId = await database.insert('exercise_name', {'name': 'Row'});
    final repository = TrainingRepository(database);
    final exercise = Exercise(exerciseNameId: nameId, reps: 8, kgs: 40);
    final training = await repository.insertTraining(
      Training(title: 'A', exercises: [exercise, exercise]),
    );
    final other = await repository.insertTraining(
      Training(title: 'B', exercises: [exercise]),
    );
    final kept = training.exercises.first;

    await repository.updateTraining(training.copyWith(exercises: [kept]));

    expect((await database.query('exercise')).map((row) => row['id']), [
      kept.id,
      other.exercises.single.id,
    ]);
  });

  test('deleting a training removes only its own exercise links', () async {
    final nameId = await database.insert('exercise_name', {'name': 'Row'});
    final repository = TrainingRepository(database);
    final exercise = Exercise(exerciseNameId: nameId, reps: 8, kgs: 40);
    final training = await repository.insertTraining(
      Training(title: 'A', exercises: [exercise, exercise]),
    );
    final other = await repository.insertTraining(
      Training(title: 'B', exercises: [exercise]),
    );

    await repository.deleteTraining(training.id!);

    expect(
      (await database.query(
        'training_exercises',
      )).map((row) => row['training_id']),
      [other.id],
    );
  });

  test(
    'listing trainings keeps order, empty routines and planned sets',
    () async {
      final firstNameId = await database.insert('exercise_name', {
        'name': 'First Lift',
      });
      final secondNameId = await database.insert('exercise_name', {
        'name': 'Second Lift',
      });
      final repository = TrainingRepository(database);
      await repository.insertTraining(
        Training(
          title: 'Full',
          description: 'Both lifts',
          exercises: [
            Exercise(
              exerciseNameId: secondNameId,
              reps: 10,
              kgs: 20,
              plannedSets: 2,
            ),
            Exercise(
              exerciseNameId: firstNameId,
              reps: 8,
              kgs: 40,
              plannedSets: 4,
            ),
          ],
        ),
      );
      await repository.insertTraining(
        const Training(title: 'Empty', exercises: []),
      );

      final trainings = await repository.getTrainings();

      expect(trainings.map((training) => training.title), ['Full', 'Empty']);
      expect(trainings.first.description, 'Both lifts');
      expect(trainings.first.exercises.map((e) => e.exerciseName), [
        'Second Lift',
        'First Lift',
      ]);
      expect(trainings.first.exercises.map((e) => e.plannedSets), [2, 4]);
      expect(trainings.last.exercises, isEmpty);
    },
  );

  test(
    'goals reference exercise-name IDs when their exercise IDs differ',
    () async {
      final customNameId = await database.insert('exercise_name', {
        'name': 'Custom Lift',
      });
      final otherNameId = await database.insert('exercise_name', {
        'name': 'Other Lift',
      });
      await database.insert('exercise', {
        'id': 101,
        'exercise_name_id': customNameId,
        'reps': 0,
        'kgs': 0.0,
      });
      await database.insert('exercise', {
        'id': 102,
        'exercise_name_id': otherNameId,
        'reps': 0,
        'kgs': 0.0,
      });

      final inserted = await GoalRepository(
        database,
      ).insertGoal(Goal(exerciseId: customNameId, reps: 8, kgs: 80.0));

      expect(inserted.exerciseId, customNameId);
      expect(
        (await GoalRepository(database).getGoals()).single.exerciseId,
        customNameId,
      );
      expect(
        (await database.query('goal')).single['exercise_id'],
        customNameId,
      );
      expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    },
  );

  test('seeding twice leaves existing exercise and user rows intact', () async {
    final customNameId = await database.insert('exercise_name', {
      'name': 'My Custom Exercise',
    });
    final existingExerciseId = await database.insert('exercise', {
      'exercise_name_id': customNameId,
      'reps': 12,
      'kgs': 42.5,
    });

    await insertDefaultExercises(database);
    await insertDefaultExercises(database);

    final customExercises = await database.query(
      'exercise',
      where: 'exercise_name_id = ?',
      whereArgs: [customNameId],
    );
    expect(customExercises, hasLength(1));
    expect(customExercises.single['id'], existingExerciseId);
    expect(customExercises.single['reps'], 12);
    expect(customExercises.single['kgs'], 42.5);
    expect(
      await database.rawQuery('''
        SELECT exercise_name_id, COUNT(*) AS count
        FROM exercise
        GROUP BY exercise_name_id
        HAVING COUNT(*) > 1
      '''),
      isEmpty,
    );
  });

  test(
    'version 5 and 6 migrations preserve data and backfill routine order',
    () async {
      await database.close();
      database = await openDatabase(
        inMemoryDatabasePath,
        version: 1,
        onCreate: (db, version) async {
          await db.execute(createExerciseNameTableQuery);
          await db.execute(createExerciseTableQuery);
          await db.execute(createTrainingTableQuery);
          await db.execute('''
          CREATE TABLE training_exercises(
            training_id INTEGER,
            exercise_id INTEGER,
            FOREIGN KEY(training_id) REFERENCES training(id) ON DELETE CASCADE,
            FOREIGN KEY(exercise_id) REFERENCES exercise(id)
          )
        ''');
          await db.execute(createLoggerTableQuery);
          await db.execute('''
          CREATE TABLE sets(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            exercise_id INTEGER,
            log_id INTEGER,
            reps INTEGER,
            kgs REAL,
            FOREIGN KEY(exercise_id) REFERENCES exercise(id),
            FOREIGN KEY(log_id) REFERENCES log(id)
          )
        ''');
          await db.execute('''
          CREATE TABLE goal(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            exercise_id INTEGER,
            reps INTEGER,
            kgs REAL,
            target_type TEXT,
            FOREIGN KEY(exercise_id) REFERENCES exercise(id)
          )
        ''');
        },
      );
      await database.execute('PRAGMA foreign_keys = ON');

      final intendedNameId = await database.insert('exercise_name', {
        'name': 'Migrated Custom Lift',
      });
      final anotherNameId = await database.insert('exercise_name', {
        'name': 'Unrelated Lift',
      });
      await database.insert('exercise', {
        'id': intendedNameId,
        'exercise_name_id': anotherNameId,
        'reps': 0,
        'kgs': 0.0,
      });
      await database.insert('exercise', {
        'id': 50,
        'exercise_name_id': intendedNameId,
        'reps': 0,
        'kgs': 0.0,
      });
      final trainingId = await database.insert('training', {'title': 'Legacy'});
      await database.insert('training_exercises', {
        'training_id': trainingId,
        'exercise_id': 50,
      });
      await database.insert('training_exercises', {
        'training_id': trainingId,
        'exercise_id': intendedNameId,
      });
      final logId = await database.insert('log', {'training_id': trainingId});
      final setId = await database.insert('sets', {
        'exercise_id': 50,
        'log_id': logId,
        'reps': 6,
        'kgs': 70.0,
      });
      await database.insert('goal', {
        'id': 7,
        'exercise_id': intendedNameId,
        'reps': 10,
        'kgs': 60.0,
        'target_type': 'reps',
      });
      await database.insert('goal', {
        'id': 8,
        'exercise_id': 50,
        'reps': 8,
        'kgs': 75.0,
        'target_type': 'weight',
      });

      await database.transaction(migrateDatabaseToVersion5);
      await database.transaction(migrateDatabaseToVersion6);

      final goals = await GoalRepository(database).getGoals()
        ..sort((a, b) => a.id!.compareTo(b.id!));
      expect(goals.map((goal) => goal.id), [7, 8]);
      expect(goals.map((goal) => goal.exerciseId), [
        intendedNameId,
        intendedNameId,
      ]);
      expect(goals.map((goal) => goal.type), [GoalType.reps, GoalType.weight]);
      expect((await database.query('sets')).single['id'], setId);
      final migratedTraining = await TrainingRepository(
        database,
      ).getTraining(trainingId);
      expect(
        migratedTraining!.exercises.map((exercise) => exercise.exerciseNameId),
        [intendedNameId, anotherNameId],
      );
      expect(
        migratedTraining.exercises.map((exercise) => exercise.plannedSets),
        [3, 3],
      );
      expect(
        (await database.query(
          'training_exercises',
          where: 'training_id = ?',
          whereArgs: [trainingId],
          orderBy: 'position',
        )).map((row) => row['position']),
        [0, 1],
      );
      expect(
        (await database.rawQuery(
          'PRAGMA foreign_key_list(goal)',
        )).single['table'],
        'exercise_name',
      );
      expect(
        (await database.rawQuery('PRAGMA foreign_key_list(sets)')).singleWhere(
          (foreignKey) => foreignKey['from'] == 'log_id',
        )['on_delete'],
        'CASCADE',
      );
      expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    },
  );
}
