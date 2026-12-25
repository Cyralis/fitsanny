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

    expect(
      await fileService.backupDatabase(database.path, database: database),
      isTrue,
    );
    await write;

    expect(await names('${backupDirectory.path}/fitsanny_backup.db'), [
      'a',
      'b',
      'c',
    ]);
    await database.close();
  });

  test('backup keeps an existing backup when the database is empty', () async {
    final database = await openDatabase(
      '${temporaryDirectory.path}/fitsanny.db',
    );
    await backupDirectory.create(recursive: true);
    final backup = File('${backupDirectory.path}/fitsanny_backup.db');
    await backup.writeAsString('previous good backup');

    await expectLater(
      fileService.backupDatabase(database.path),
      throwsA(isA<FileSystemException>()),
    );
    expect(await backup.readAsString(), 'previous good backup');
    expect(
      backupDirectory.listSync().map((e) => e.path),
      [backup.path],
      reason: 'temporary copy is cleaned up',
    );
    await database.close();
  });

  test('first backup of an empty database is still written', () async {
    final database = await openDatabase(
      '${temporaryDirectory.path}/fitsanny.db',
    );

    expect(await fileService.backupDatabase(database.path), isTrue);
    expect(
      File('${backupDirectory.path}/fitsanny_backup.db').existsSync(),
      isTrue,
    );
    await database.close();
  });

  test('readDatabase returns the data of the open database', () async {
    final database = await createDatabase('a');

    final bytes = await fileService.readDatabase(database.path);
    final copy = File('${temporaryDirectory.path}/export.db');
    await copy.writeAsBytes(bytes);

    expect(await names(copy.path), ['a']);
    expect(database.isOpen, isTrue);
    await database.close();
  });

  test('backup and read leave the app database open', () async {
    final database = await createDatabase('a');

    await fileService.backupDatabase(database.path);
    await fileService.readDatabase(database.path);
    expect(database.isOpen, isTrue);

    await fileService.backupDatabase(database.path, database: database);
    await fileService.readDatabase(database.path, database: database);
    expect(database.isOpen, isTrue);
    expect(await database.query('item'), hasLength(1));
    await database.close();
  });

  test('a copy opened by the service uses its own closed connection', () async {
    final database = await createDatabase('a');
    final backup = File('${backupDirectory.path}/fitsanny_backup.db');

    expect(await fileService.backupDatabase(database.path), isTrue);
    expect(await names(backup.path), ['a']);
    // The shared instance is the one the app holds, still usable afterwards.
    await database.insert('item', {'name': 'b'});
    expect(await database.query('item'), hasLength(2));
    await database.close();
  });

  test('readDatabase does not create a missing database', () async {
    final path = '${temporaryDirectory.path}/fitsanny.db';

    await expectLater(
      fileService.readDatabase(path),
      throwsA(isA<FileSystemException>()),
    );
    expect(File(path).existsSync(), isFalse);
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
