import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/services/file_service.dart';

/// Backs up the database, throwing if backup storage is unavailable.
Future<void> backupOrThrow(
  FileService fileService,
  DatabaseCubit databaseCubit,
) async {
  final backedUp = await fileService.backupDatabase(
    await databaseCubit.databasePath,
    database: databaseCubit.database,
  );
  if (!backedUp) throw StateError('Backup storage is unavailable');
}
