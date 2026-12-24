import 'dart:io';

import 'package:fitsanny/services/file_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory temporaryDirectory;
  late Directory backupDirectory;
  late FileService fileService;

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

  Future<Database> createDatabase(String name) async {
    final database = await openDatabase(
      '${temporaryDirectory.path}/fitsanny.db',
    );
    await database.execute('CREATE TABLE item(name TEXT)');
    await database.insert('item', {'name': name});
    return database;
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp('fitsanny_test');
    backupDirectory = Directory('${temporaryDirectory.path}/backups');
    fileService = FileService(backupDirectory: backupDirectory.path);
  });

  tearDown(() async {
    await temporaryDirectory.delete(recursive: true);
  });

  test('backup replaces only after the new copy completes', () async {
    final database = await createDatabase('new');
    final backup = File('${backupDirectory.path}/fitsanny_backup.db');
    await backupDirectory.create(recursive: true);
    await backup.writeAsString('previous good backup');

    expect(await fileService.backupDatabase(database.path), isTrue);
    expect(await names(backup.path), ['new']);

    await database.close();
    await File(database.path).delete();
    await expectLater(
      fileService.backupDatabase(database.path),
      throwsA(isA<FileSystemException>()),
    );
    expect(await names(backup.path), ['new']);
  });

  test('backup waits for an in-flight transaction', () async {
    final database = await createDatabase('a');
    final write = database.transaction((txn) async {
      await txn.insert('item', {'name': 'b'});
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await txn.insert('item', {'name': 'c'});
    });

    expect(await fileService.backupDatabase(database.path), isTrue);
    await write;

    expect(await names('${backupDirectory.path}/fitsanny_backup.db'), [
      'a',
      'b',
      'c',
    ]);
    await database.close();
  });

  test('restore refuses to overwrite an existing database', () async {
    await backupDirectory.create(recursive: true);
    final backup = File('${backupDirectory.path}/fitsanny_backup.db');
    await backup.writeAsString('backup data');
    final database = File('${temporaryDirectory.path}/fitsanny.db');
    await database.writeAsString('existing user data');

    await expectLater(
      fileService.restoreDatabase(database.path),
      throwsA(isA<FileSystemException>()),
    );
    expect(await database.readAsString(), 'existing user data');
    expect(await backup.readAsString(), 'backup data');
  });
}
