import 'package:fitsanny/model/log.dart';
import 'package:fitsanny/model/performance.dart';
import 'package:fitsanny/model/recent_exercise.dart';
import 'package:fitsanny/model/set.dart';
import 'package:fitsanny/utils/database_constants.dart';
import 'package:fitsanny/utils/logs_utils.dart';
import 'package:sqflite/sqflite.dart';

class LogRepository {
  LogRepository(Database database) : _database = database;

  final Database _database;

  Future<List<Log>> getLatestLogsForTraining(int trainingId) async {
    final rows = await _database.rawQuery('''
    SELECT
      l.id AS log_id,
      l.training_id,
      l.created_at,
      s.id AS set_id,
      s.exercise_id AS set_exercise_id,
      s.reps AS set_reps,
      s.kgs AS set_kgs
    FROM
      ${getDatabaseTable(DatabaseTablesEnum.log)} l
    JOIN
      ${getDatabaseTable(DatabaseTablesEnum.set)} s ON s.log_id = l.id
    WHERE
      l.training_id = $trainingId
      AND l.created_at = (
        SELECT MAX(created_at)
        FROM log
        WHERE training_id = $trainingId
      )
    ''');

    return fromLogsWithSetMapToFlutterClasses(rows);
  }

  Future<List<Log>> getLogsBetween(
    DateTime start,
    DateTime end, {
    String? exerciseName,
  }) async {
    final startStr = start.toIso8601String();
    final endStr = end.toIso8601String();

    // Base query parts
    final logTable = getDatabaseTable(DatabaseTablesEnum.log);
    final setTable = getDatabaseTable(DatabaseTablesEnum.set);
    final exerciseTable = getDatabaseTable(DatabaseTablesEnum.exercise);
    final exerciseNameTable = getDatabaseTable(DatabaseTablesEnum.exerciseName);

    final baseSelect = '''
    SELECT
      l.id AS log_id,
      l.training_id,
      l.created_at,
      t.title AS training_name,
      s.id AS set_id,
      s.exercise_id AS set_exercise_id,
      s.reps AS set_reps,
      s.kgs AS set_kgs
  ''';

    final baseFrom =
        '''
    FROM $logTable l
    JOIN $setTable s ON s.log_id = l.id
    LEFT JOIN ${getDatabaseTable(DatabaseTablesEnum.training)} t ON l.training_id = t.id
  ''';

    // Optional join + where parts
    String joinClause = '';
    String whereClause =
        'WHERE julianday(l.created_at) BETWEEN julianday(?) AND julianday(?)';
    final List<Object?> whereArgs = [startStr, endStr];

    if (exerciseName != null && exerciseName.isNotEmpty) {
      joinClause =
          '''
      JOIN $exerciseTable e ON s.exercise_id = e.id
      JOIN $exerciseNameTable en ON e.exercise_name_id = en.id
    ''';
      whereClause += ' AND LOWER(en.name) = ?';
      whereArgs.add(exerciseName);
    }

    final orderBy = 'ORDER BY l.created_at DESC, l.id DESC, s.id';

    final sql =
        '''
    $baseSelect
    $baseFrom
    $joinClause
    $whereClause
    $orderBy
  ''';

    final rows = await _database.rawQuery(sql, whereArgs);

    return fromLogsWithSetMapToFlutterClasses(rows);
  }

  Future<List<Log>> getLogsForDay(DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final nextDay = start.add(const Duration(days: 1));
    final rows = await _database.rawQuery(
      '''
      SELECT l.id AS log_id, l.training_id, l.created_at,
        t.title AS training_name,
        s.id AS set_id, s.exercise_id AS set_exercise_id,
        s.reps AS set_reps, s.kgs AS set_kgs
      FROM ${getDatabaseTable(DatabaseTablesEnum.log)} l
      LEFT JOIN ${getDatabaseTable(DatabaseTablesEnum.training)} t ON t.id = l.training_id
      LEFT JOIN ${getDatabaseTable(DatabaseTablesEnum.set)} s ON s.log_id = l.id
      WHERE julianday(l.created_at) >= julianday(?)
        AND julianday(l.created_at) < julianday(?)
      ORDER BY l.created_at DESC, l.id DESC, s.id
      ''',
      [start.toIso8601String(), nextDay.toIso8601String()],
    );

    final logsById = <int, Log>{};
    for (final row in rows) {
      final logId = row['log_id'] as int;
      final log = logsById.putIfAbsent(
        logId,
        () => Log(
          id: logId,
          trainingId: row['training_id'] as int,
          trainingName: row['training_name'] as String?,
          createdAt: row['created_at'] == null
              ? null
              : DateTime.tryParse(row['created_at'] as String),
          sets: const [],
        ),
      );
      if (row['set_id'] != null) {
        logsById[logId] = log.copyWith(
          sets: [
            ...log.sets,
            Set(
              id: row['set_id'] as int,
              exerciseId: row['set_exercise_id'] as int,
              logId: logId,
              reps: row['set_reps'] as int,
              kgs: (row['set_kgs'] as num).toDouble(),
            ),
          ],
        );
      }
    }
    return logsById.values.toList();
  }

  Future<List<DailyWorkoutSummary>> getDailyWorkoutSummaries(
    DateTime start,
    DateTime end,
  ) async {
    final rows = await _database.rawQuery(
      '''
      SELECT date(l.created_at) AS workout_date,
        COUNT(DISTINCT l.id) AS workout_count,
        COALESCE(SUM(COALESCE(s.reps, 0) * COALESCE(s.kgs, 0.0)), 0.0) AS volume
      FROM ${getDatabaseTable(DatabaseTablesEnum.log)} l
      LEFT JOIN ${getDatabaseTable(DatabaseTablesEnum.set)} s ON s.log_id = l.id
      WHERE l.created_at IS NOT NULL
        AND julianday(l.created_at) BETWEEN julianday(?) AND julianday(?)
      GROUP BY date(l.created_at)
      ORDER BY date(l.created_at)
      ''',
      [start.toIso8601String(), end.toIso8601String()],
    );

    return rows
        .map(
          (row) => DailyWorkoutSummary(
            date: DateTime.parse(row['workout_date'] as String),
            workoutCount: row['workout_count'] as int,
            volume: (row['volume'] as num).toDouble(),
          ),
        )
        .toList();
  }

  Future<List<ExercisePerformancePoint>> getExercisePerformance(
    int exerciseNameId, {
    DateTime? start,
    DateTime? end,
  }) async {
    final whereClause = StringBuffer(
      'WHERE e.exercise_name_id = ? AND l.created_at IS NOT NULL',
    );
    final whereArgs = <Object?>[exerciseNameId];
    if (start != null && end != null) {
      whereClause.write(
        ' AND julianday(l.created_at) BETWEEN julianday(?) AND julianday(?)',
      );
      whereArgs
        ..add(start.toIso8601String())
        ..add(end.toIso8601String());
    }

    final rows = await _database.rawQuery('''
      SELECT date(l.created_at) AS workout_date,
        COALESCE(MAX(s.kgs), 0.0) AS top_weight,
        COALESCE(SUM(COALESCE(s.reps, 0) * COALESCE(s.kgs, 0.0)), 0.0) AS volume
      FROM ${getDatabaseTable(DatabaseTablesEnum.log)} l
      JOIN ${getDatabaseTable(DatabaseTablesEnum.set)} s ON s.log_id = l.id
      JOIN ${getDatabaseTable(DatabaseTablesEnum.exercise)} e ON e.id = s.exercise_id
      $whereClause
      GROUP BY date(l.created_at)
      ORDER BY date(l.created_at)
    ''', whereArgs);

    return rows
        .map(
          (row) => ExercisePerformancePoint(
            date: DateTime.parse(row['workout_date'] as String),
            topWeight: (row['top_weight'] as num).toDouble(),
            volume: (row['volume'] as num).toDouble(),
          ),
        )
        .toList();
  }

  Future<Log> insertLog(Log log) async {
    final newLogId = await _database.insert(
      getDatabaseTable(DatabaseTablesEnum.log),
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.fail,
    );
    return log.copyWith(id: newLogId);
  }

  Future<List<Log>> insertLogs(List<Log> logs) async {
    final List<Log> newLogs = [];
    await _database.transaction((txn) async {
      for (Log log in logs) {
        log = log.copyWith(
          id: await txn.insert(
            getDatabaseTable(DatabaseTablesEnum.log),
            log.toMap(),
            conflictAlgorithm: ConflictAlgorithm.fail,
          ),
        );

        final newSets = <Set>[];
        for (final set in await _withAdHocExercises(txn, log.sets)) {
          final newSetId = await txn.insert(
            getDatabaseTable(DatabaseTablesEnum.set),
            set.copyWith(logId: log.id).toMap(),
            conflictAlgorithm: ConflictAlgorithm.fail,
          );
          newSets.add(set.copyWith(id: newSetId));
        }
        log = log.copyWith(sets: newSets);

        newLogs.add(log);
      }
    });
    return newLogs;
  }

  Future<int?> getLatestLoggedExerciseNameId() async {
    final rows = await _database.rawQuery('''
      SELECT e.exercise_name_id
      FROM ${getDatabaseTable(DatabaseTablesEnum.log)} l
      JOIN ${getDatabaseTable(DatabaseTablesEnum.set)} s ON s.log_id = l.id
      JOIN ${getDatabaseTable(DatabaseTablesEnum.exercise)} e ON e.id = s.exercise_id
      WHERE e.exercise_name_id IS NOT NULL
      ORDER BY julianday(l.created_at) DESC, l.id DESC, s.id DESC
      LIMIT 1
    ''');
    return rows.isEmpty ? null : rows.first['exercise_name_id'] as int?;
  }

  Future<List<Set>> getLatestSetsForExerciseName(int exerciseNameId) async {
    final rows = await _database.rawQuery(
      '''
      SELECT s.id, s.exercise_id, s.log_id, s.reps, s.kgs
      FROM ${getDatabaseTable(DatabaseTablesEnum.log)} l
      JOIN ${getDatabaseTable(DatabaseTablesEnum.set)} s ON s.log_id = l.id
      JOIN ${getDatabaseTable(DatabaseTablesEnum.exercise)} e ON e.id = s.exercise_id
      WHERE e.exercise_name_id = ?
        AND l.id = (
          SELECT latest_log.id
          FROM ${getDatabaseTable(DatabaseTablesEnum.log)} latest_log
          JOIN ${getDatabaseTable(DatabaseTablesEnum.set)} latest_set
            ON latest_set.log_id = latest_log.id
          JOIN ${getDatabaseTable(DatabaseTablesEnum.exercise)} latest_exercise
            ON latest_exercise.id = latest_set.exercise_id
          WHERE latest_exercise.exercise_name_id = ?
          ORDER BY julianday(latest_log.created_at) DESC, latest_log.id DESC
          LIMIT 1
        )
      ORDER BY s.id
      ''',
      [exerciseNameId, exerciseNameId],
    );

    return rows.map(Set.fromMap).toList();
  }

  Future<Set?> getLatestSetForExercise(int exerciseNameId) async {
    final rows = await _database.rawQuery(
      '''
    SELECT
      s.id,
      s.exercise_id,
      s.log_id,
      s.reps,
      s.kgs
    FROM
      ${getDatabaseTable(DatabaseTablesEnum.set)} s
    JOIN
      ${getDatabaseTable(DatabaseTablesEnum.log)} l ON s.log_id = l.id
    JOIN
      ${getDatabaseTable(DatabaseTablesEnum.exercise)} e ON s.exercise_id = e.id
    WHERE
      e.exercise_name_id = ?
    ORDER BY
      julianday(l.created_at) DESC, l.id DESC, s.id DESC
    LIMIT 1
    ''',
      [exerciseNameId],
    );

    if (rows.isNotEmpty) {
      return Set.fromMap(rows.first);
    }
    return null;
  }

  /// A set whose exercise is not in the training yet carries the negated id of
  /// its exercise name. Each such exercise gets one exercise row here, in the
  /// same transaction as the sets, so a log that fails to save leaves no row.
  Future<List<Set>> _withAdHocExercises(
    DatabaseExecutor txn,
    List<Set> sets,
  ) async {
    final rowIds = <int, int>{};
    final resolved = <Set>[];
    for (final set in sets) {
      if (set.exerciseId >= 0) {
        resolved.add(set);
        continue;
      }
      final rowId = rowIds[set.exerciseId] ??= await txn.insert(
        getDatabaseTable(DatabaseTablesEnum.exercise),
        {'exercise_name_id': -set.exerciseId, 'reps': set.reps, 'kgs': set.kgs},
      );
      resolved.add(set.copyWith(exerciseId: rowId));
    }
    return resolved;
  }

  /// The exercises logged most recently, newest first, each with its last set.
  Future<List<RecentExercise>> getRecentExercises({int limit = 5}) async {
    final setTable = getDatabaseTable(DatabaseTablesEnum.set);
    final logTable = getDatabaseTable(DatabaseTablesEnum.log);
    final exerciseTable = getDatabaseTable(DatabaseTablesEnum.exercise);
    final nameTable = getDatabaseTable(DatabaseTablesEnum.exerciseName);
    final rows = await _database.rawQuery(
      '''
      SELECT en.id AS name_id, en.name, l.created_at, s.reps, s.kgs
      FROM $nameTable en
      JOIN $exerciseTable e ON e.exercise_name_id = en.id
      JOIN $setTable s ON s.exercise_id = e.id
      JOIN $logTable l ON l.id = s.log_id
      WHERE s.id = (
        SELECT s2.id
        FROM $setTable s2
        JOIN $logTable l2 ON l2.id = s2.log_id
        JOIN $exerciseTable e2 ON e2.id = s2.exercise_id
        WHERE e2.exercise_name_id = en.id
        ORDER BY julianday(l2.created_at) DESC, l2.id DESC, s2.id DESC
        LIMIT 1
      )
      ORDER BY julianday(l.created_at) DESC, l.id DESC, en.id
      LIMIT ?
      ''',
      [limit],
    );
    return rows
        .map(
          (row) => RecentExercise(
            exerciseNameId: row['name_id'] as int,
            name: row['name'] as String,
            lastReps: row['reps'] as int,
            lastKgs: (row['kgs'] as num).toDouble(),
            lastDate: row['created_at'] == null
                ? null
                : DateTime.tryParse(row['created_at'] as String),
          ),
        )
        .toList();
  }

  /// Names of the given exercise rows, for sets whose exercise is not part of
  /// the training.
  Future<Map<int, String>> getExerciseNamesForExerciseIds(
    Iterable<int> exerciseIds,
  ) async {
    final ids = exerciseIds.toSet().toList();
    if (ids.isEmpty) return {};
    final rows = await _database.rawQuery('''
      SELECT e.id, en.name
      FROM ${getDatabaseTable(DatabaseTablesEnum.exercise)} e
      JOIN ${getDatabaseTable(DatabaseTablesEnum.exerciseName)} en
        ON en.id = e.exercise_name_id
      WHERE e.id IN (${List.filled(ids.length, '?').join(', ')})
      ''', ids);
    return {for (final row in rows) row['id'] as int: row['name'] as String};
  }

  Future<void> updateLog(Log log) async {
    await _database.transaction((txn) async {
      // Update the log entry
      await txn.update(
        getDatabaseTable(DatabaseTablesEnum.log),
        log.toMap(),
        where: 'id = ?',
        whereArgs: [log.id],
      );

      // Delete existing sets for this log
      await txn.delete(
        getDatabaseTable(DatabaseTablesEnum.set),
        where: 'log_id = ?',
        whereArgs: [log.id],
      );

      // Insert new sets
      for (final set in await _withAdHocExercises(txn, log.sets)) {
        await txn.insert(
          getDatabaseTable(DatabaseTablesEnum.set),
          set.copyWith(logId: log.id).toMap(),
          conflictAlgorithm: ConflictAlgorithm.fail,
        );
      }
    });
  }
}
