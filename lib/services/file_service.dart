import 'dart:io';
import 'package:external_path/external_path.dart';
import 'package:file_picker/file_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

class FileService {
  FileService({String? backupDirectory}) : _backupDirectory = backupDirectory;

  final String? _backupDirectory;

  /// Request storage permissions only when a backup operation needs them.
  Future<bool> requestStoragePermission() async {
    try {
      if (Platform.isAndroid) {
        final manageStatus = await Permission.manageExternalStorage.status;
        if (manageStatus.isGranted) return true;

        final manageRequest = await Permission.manageExternalStorage.request();
        if (manageRequest.isGranted) return true;

        final storageStatus = await Permission.storage.request();
        return storageStatus.isGranted;
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> openStorageSettings() async {
    await openAppSettings();
  }

  Future<bool> saveFile(String fileName, List<int> bytes) async {
    final selectedDirectory = await FilePicker.platform.getDirectoryPath();
    if (selectedDirectory == null) return false;

    await File('$selectedDirectory/$fileName').writeAsBytes(bytes, flush: true);
    return true;
  }

  /// Get the backup directory in external storage Documents folder.
  Future<String?> getBackupDirectory() async {
    try {
      if (_backupDirectory != null) {
        await Directory(_backupDirectory).create(recursive: true);
        return _backupDirectory;
      }

      if (!await requestStoragePermission()) {
        return null;
      }

      final documentsDir = await ExternalPath.getExternalStoragePublicDirectory(
        ExternalPath.DIRECTORY_DOCUMENTS,
      );
      final backupDir = Directory('$documentsDir/Fitsanny');
      await backupDir.create(recursive: true);
      return backupDir.path;
    } catch (e) {
      return null;
    }
  }

  /// Backs up the database at [databasePath]. Pass the app's open [database]
  /// so the copy queues behind its in-flight writes; it is never closed here.
  Future<bool> backupDatabase(String databasePath, {Database? database}) async {
    final backupDir = await getBackupDirectory();
    if (backupDir == null) return false;

    final dbFile = File(databasePath);
    if (!await dbFile.exists()) {
      throw FileSystemException('Database file does not exist', databasePath);
    }

    final backupFile = File('$backupDir/fitsanny_backup.db');
    final temporaryFile = File(
      '${backupFile.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    try {
      await _copyDatabase(databasePath, temporaryFile.path, database);
      if (await backupFile.exists() && !await _hasTables(temporaryFile.path)) {
        throw FileSystemException(
          'Refusing to replace an existing backup with an empty database',
          databasePath,
        );
      }
      await temporaryFile.rename(backupFile.path);
      return true;
    } finally {
      if (await temporaryFile.exists()) await temporaryFile.delete();
    }
  }

  /// Whether the database file at [path] contains at least one user table.
  Future<bool> _hasTables(String path) async {
    if (await File(path).length() == 0) return false;
    final database = await openReadOnlyDatabase(path, singleInstance: false);
    try {
      final tables = await database.rawQuery(
        "SELECT 1 FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%' LIMIT 1",
      );
      return tables.isNotEmpty;
    } finally {
      await database.close();
    }
  }

  /// Bytes of a consistent copy of the database, for export.
  Future<List<int>> readDatabase(
    String databasePath, {
    Database? database,
  }) async {
    if (!await File(databasePath).exists()) {
      throw FileSystemException('Database file does not exist', databasePath);
    }
    final directory = await Directory.systemTemp.createTemp('fitsanny_export');
    try {
      final copy = '${directory.path}/fitsanny.db';
      await _copyDatabase(databasePath, copy, database);
      return await File(copy).readAsBytes();
    } finally {
      await directory.delete(recursive: true);
    }
  }

  /// Copies [databasePath] to [targetPath] with `VACUUM INTO`. Uses [database]
  /// when given (owned by the caller, left open); otherwise opens a private
  /// connection and closes it, never touching a shared instance.
  Future<void> _copyDatabase(
    String databasePath,
    String targetPath,
    Database? database,
  ) async {
    // A versionless openDatabase creates an empty file when none exists.
    if (!await File(databasePath).exists()) {
      throw FileSystemException('Database file does not exist', databasePath);
    }
    final owned = database == null;
    final db =
        database ?? await openDatabase(databasePath, singleInstance: false);
    try {
      await db.execute('VACUUM INTO ?', [targetPath]);
    } on DatabaseException catch (e) {
      if (!e.isSyntaxError()) rethrow;
      // SQLite < 3.27 (Android 10 and older): block writers while copying.
      await db.transaction(
        (_) => File(databasePath).copy(targetPath),
        exclusive: true,
      );
    } finally {
      if (owned) await db.close();
    }
  }

  /// Check for a backup. Throws when storage access is unavailable so startup
  /// cannot mistake an inaccessible backup for an absent one.
  Future<bool> hasBackup() async {
    final backupDir = await getBackupDirectory();
    if (backupDir == null) {
      throw FileSystemException('Backup storage is unavailable');
    }
    return File('$backupDir/fitsanny_backup.db').exists();
  }

  /// Restore only into a missing database; the existing backup is left intact.
  Future<bool> restoreDatabase(String databasePath) async {
    final backupDir = await getBackupDirectory();
    if (backupDir == null) {
      throw FileSystemException('Backup storage is unavailable');
    }

    final backupFile = File('$backupDir/fitsanny_backup.db');
    if (!await backupFile.exists()) return false;

    final databaseFile = File(databasePath);
    if (await databaseFile.exists()) {
      throw FileSystemException(
        'Refusing to overwrite an existing database',
        databasePath,
      );
    }

    final temporaryFile = File('$databasePath.restore.tmp');
    try {
      await backupFile.copy(temporaryFile.path);
      await temporaryFile.rename(databasePath);
      return true;
    } finally {
      if (await temporaryFile.exists()) await temporaryFile.delete();
    }
  }
}
