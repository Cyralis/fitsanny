import 'package:fitsanny/utils/database_constants.dart';

final String createExerciseNameTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.exerciseName)}(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT UNIQUE
)
''';

final String createExerciseTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.exercise)}(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  exercise_name_id INTEGER,
  reps INTEGER,
  kgs REAL,
  FOREIGN KEY(exercise_name_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.exerciseName)}(id)
)
''';

final String createTrainingTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.training)}(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT,
  description TEXT
)
''';
final String createTrainingExercisesTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.trainingExercise)}(
  training_id INTEGER,
  exercise_id INTEGER,
  position INTEGER NOT NULL DEFAULT 0,
  planned_sets INTEGER NOT NULL DEFAULT 3,
  FOREIGN KEY(training_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.training)}(id) ON DELETE CASCADE,
  FOREIGN KEY(exercise_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.exercise)}(id)
)
''';
final String createLoggerTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.log)}(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  training_id INTEGER,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY(training_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.training)}(id) ON DELETE SET NULL
)
''';
final String createSetTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.set)}(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  exercise_id INTEGER,
  log_id INTEGER,
  reps INTEGER,
  kgs REAL,
  FOREIGN KEY(exercise_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.exercise)}(id),
  FOREIGN KEY(log_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.log)}(id) ON DELETE CASCADE
)
    ''';

final String createGoalTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.goal)}(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  exercise_id INTEGER,
  reps INTEGER,
  kgs REAL,
  target_type TEXT,
  FOREIGN KEY(exercise_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.exerciseName)}(id)
)
''';
