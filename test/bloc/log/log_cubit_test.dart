import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/bloc/log/log_cubit.dart';
import 'package:fitsanny/model/log.dart';
import 'package:fitsanny/repositories/log_repository.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLogRepository extends Mock implements LogRepository {}

class MockFileService extends Mock implements FileService {}

class MockDatabaseCubit extends Mock implements DatabaseCubit {}

void main() {
  group('LogCubit', () {
    late LogRepository logRepository;
    late FileService fileService;
    late DatabaseCubit databaseCubit;
    late LogCubit logCubit;

    setUp(() {
      registerFallbackValue(DateTime.now());
      registerFallbackValue(
        Log(id: 0, trainingId: 0, sets: [], createdAt: DateTime(2026)),
      );

      logRepository = MockLogRepository();
      fileService = MockFileService();
      databaseCubit = MockDatabaseCubit();

      when(
        () => databaseCubit.databasePath,
      ).thenAnswer((_) async => 'path/to/db');
      when(
        () => fileService.backupDatabase(any()),
      ).thenAnswer((_) async => true);

      logCubit = LogCubit(
        repository: logRepository,
        fileService: fileService,
        databaseCubit: databaseCubit,
      );
    });

    final log1 = Log(id: 1, trainingId: 1, sets: [], createdAt: DateTime.now());
    final log2 = Log(id: 2, trainingId: 1, sets: [], createdAt: DateTime.now());

    blocTest<LogCubit, LogState>(
      'addLogs reloads the previous time span view',
      build: () {
        when(
          () => logRepository.getLogsBetween(any(), any()),
        ).thenAnswer((_) async => [log1]);
        when(
          () => logRepository.insertLogs(any()),
        ).thenAnswer((_) async => [log2]);
        return logCubit;
      },
      act: (cubit) async {
        await cubit.loadLogsTimeSpan(DateTime.now(), DateTime.now());
        await cubit.addLogs([log2]);
      },
      verify: (_) {
        verify(() => logRepository.getLogsBetween(any(), any())).called(2);
      },
    );

    test('addLogs waits for its backup before reporting success', () async {
      final backup = Completer<bool>();
      when(
        () => logRepository.insertLogs(any()),
      ).thenAnswer((_) async => [log2]);
      when(
        () => fileService.backupDatabase(any()),
      ).thenAnswer((_) => backup.future);

      bool? completed;
      final write = logCubit.addLogs([
        log2,
      ], onComplete: (success, {data}) => completed = success);
      await Future<void>.delayed(Duration.zero);

      expect(completed, isNull);
      backup.complete(true);
      await write;
      expect(completed, isTrue);
      await logCubit.close();
    });

    test(
      'addLogs reports a saved log when backup storage is unavailable',
      () async {
        when(
          () => logRepository.insertLogs(any()),
        ).thenAnswer((_) async => [log2]);
        when(
          () => fileService.backupDatabase(any()),
        ).thenAnswer((_) async => false);

        dynamic completionData;
        bool? completed;
        await logCubit.addLogs(
          [log2],
          onComplete: (success, {data}) {
            completed = success;
            completionData = data;
          },
        );

        expect(completed, isFalse);
        expect(completionData, containsPair('saved', true));
        expect(logCubit.state, isA<LogError>());
        expect((logCubit.state as LogError).message, contains('saved locally'));
        await logCubit.close();
      },
    );
  });
}
