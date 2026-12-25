import 'dart:io';

import 'package:fitsanny/bloc/database/backup_or_throw.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Points the cubit at a database path under the test directory instead of
/// the platform databases directory.
class _PathDatabaseCubit extends DatabaseCubit {
  _PathDatabaseCubit(this._path);

  final String _path;

  @override
  Future<String> get databasePath async => _path;
}

void main() {
  late Directory temporaryDirectory;
  late Directory backupDirectory;
  late File backup;
  late String databasePath;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  Future<List<Object?>> names(String path) async {
    final database = await openReadOnlyDatabase(path, singleInstance: false);
    final rows = await database.query('item', orderBy: 'name');
    await database.close();
    return [for (final row in rows) row['name']];
  }

  Future<void> createDatabase(List<String> names) async {
    final database = await openDatabase(databasePath);
    await database.execute('CREATE TABLE item(name TEXT)');
    for (final name in names) {
      await database.insert('item', {'name': name});
    }
    await database.close();
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'fitsanny_backup_gate',
    );
    backupDirectory = Directory('${temporaryDirectory.path}/backups');
    await backupDirectory.create(recursive: true);
    backup = File('${backupDirectory.path}/fitsanny_backup.db');
    databasePath = '${temporaryDirectory.path}/fitsanny.db';
  });

  tearDown(() async {
    await temporaryDirectory.delete(recursive: true);
  });

  test('copies the open database into backup storage', () async {
    await createDatabase(['a', 'b']);
    final fileService = FileService(backupDirectory: backupDirectory.path);

    await backupOrThrow(fileService, _PathDatabaseCubit(databasePath));

    expect(await names(backup.path), ['a', 'b']);
  });

  test(
    'throws when backup storage is unavailable and creates no backup',
    () async {
      await createDatabase(['a']);
      // A regular file cannot contain a backup directory, so storage is
      // unavailable and backupDatabase reports false.
      final blocker = File('${temporaryDirectory.path}/blocker')
        ..writeAsStringSync('not a directory');
      final fileService = FileService(
        backupDirectory: '${blocker.path}/backups',
      );

      await expectLater(
        backupOrThrow(fileService, _PathDatabaseCubit(databasePath)),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'Backup storage is unavailable',
          ),
        ),
      );
      expect(await backup.exists(), isFalse);
      expect(await names(databasePath), ['a']);
    },
  );

  test(
    'missing database throws and never overwrites the existing backup',
    () async {
      await backup.writeAsString('previous good backup');
      final fileService = FileService(backupDirectory: backupDirectory.path);

      await expectLater(
        backupOrThrow(fileService, _PathDatabaseCubit(databasePath)),
        throwsA(isA<FileSystemException>()),
      );

      expect(await backup.readAsString(), 'previous good backup');
      // Opening the database would create an empty file at this path; the
      // missing-database guard must prevent that side effect.
      expect(await File(databasePath).exists(), isFalse);
    },
  );

  test(
    'missing database with no backup skips restore and creates nothing',
    () async {
      final fileService = FileService(backupDirectory: backupDirectory.path);

      expect(await fileService.hasBackup(), isFalse);
      expect(await fileService.restoreDatabase(databasePath), isFalse);

      expect(await File(databasePath).exists(), isFalse);
      expect(await backup.exists(), isFalse);
    },
  );
}
