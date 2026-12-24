import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/repositories/exercise_name_repository.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockExerciseNameRepository extends Mock
    implements ExerciseNameRepository {}

class MockFileService extends Mock implements FileService {}

class MockDatabaseCubit extends Mock implements DatabaseCubit {}

void main() {
  group('ExerciseNameCubit.addExerciseName backup', () {
    late ExerciseNameRepository repository;
    late FileService fileService;
    late ExerciseNameCubit cubit;

    setUp(() {
      repository = MockExerciseNameRepository();
      fileService = MockFileService();
      final databaseCubit = MockDatabaseCubit();

      when(
        () => databaseCubit.databasePath,
      ).thenAnswer((_) async => 'path/to/db');
      when(() => repository.addExerciseName(any())).thenAnswer((_) async => 7);
      when(() => repository.getExerciseNames()).thenAnswer((_) async => []);

      cubit = ExerciseNameCubit(
        repository: repository,
        fileService: fileService,
        databaseCubit: databaseCubit,
      );
    });

    tearDown(() => cubit.close());

    test('reports a failed backup and still returns the new id', () async {
      when(
        () => fileService.backupDatabase(any()),
      ).thenAnswer((_) async => false);
      var backupFailed = false;
      int? newId;

      await cubit.addExerciseName(
        'Squat',
        onComplete: (id) => newId = id,
        onBackupFailed: () => backupFailed = true,
      );

      expect(backupFailed, isTrue);
      expect(newId, 7);
      expect(cubit.state, isA<ExerciseNamesLoaded>());
    });

    test('does not report a backup failure when the backup succeeds', () async {
      when(
        () => fileService.backupDatabase(any()),
      ).thenAnswer((_) async => true);
      var backupFailed = false;

      await cubit.addExerciseName(
        'Squat',
        onBackupFailed: () => backupFailed = true,
      );

      expect(backupFailed, isFalse);
      expect(cubit.state, isA<ExerciseNamesLoaded>());
    });
  });
}
