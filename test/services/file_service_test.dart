import 'dart:io';

import 'package:fitsanny/services/file_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory temporaryDirectory;
  late Directory backupDirectory;
  late FileService fileService;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp('fitsanny_test');
    backupDirectory = Directory('${temporaryDirectory.path}/backups');
    fileService = FileService(backupDirectory: backupDirectory.path);
  });

  tearDown(() async {
    await temporaryDirectory.delete(recursive: true);
  });

  test('backup replaces only after the new copy completes', () async {
    final database = File('${temporaryDirectory.path}/fitsanny.db');
    await database.writeAsString('new database');
    final backup = File('${backupDirectory.path}/fitsanny_backup.db');
    await backupDirectory.create(recursive: true);
    await backup.writeAsString('previous good backup');

    expect(await fileService.backupDatabase(database.path), isTrue);
    expect(await backup.readAsString(), 'new database');

    await database.delete();
    await expectLater(
      fileService.backupDatabase(database.path),
      throwsA(isA<FileSystemException>()),
    );
    expect(await backup.readAsString(), 'new database');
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
