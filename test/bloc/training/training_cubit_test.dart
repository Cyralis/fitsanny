import 'dart:async';

import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/repositories/training_repository.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockTrainingRepository extends Mock implements TrainingRepository {}

class MockFileService extends Mock implements FileService {}

class MockDatabaseCubit extends Mock implements DatabaseCubit {}

void main() {
  group('TrainingCubit', () {
    final training = Training(id: 1, title: 'Legs', exercises: []);
    late TrainingRepository repository;
    late FileService fileService;
    late TrainingCubit cubit;

    setUp(() {
      repository = MockTrainingRepository();
      fileService = MockFileService();
      final databaseCubit = MockDatabaseCubit();

      when(
        () => databaseCubit.databasePath,
      ).thenAnswer((_) async => 'path/to/db');
      when(() => repository.updateTraining(training)).thenAnswer((_) async {});
      when(() => repository.getTrainings()).thenAnswer((_) async => [training]);

      cubit = TrainingCubit(
        repository: repository,
        fileService: fileService,
        databaseCubit: databaseCubit,
      );
    });

    tearDown(() => cubit.close());

    test('updateTraining waits for its backup before success', () async {
      final backup = Completer<bool>();
      when(
        () => fileService.backupDatabase(any()),
      ).thenAnswer((_) => backup.future);

      bool? completed;
      final write = cubit.updateTraining(
        training,
        onComplete: (success) => completed = success,
      );
      await Future<void>.delayed(Duration.zero);

      expect(completed, isNull);
      expect(cubit.state, isA<TrainingsLoading>());
      backup.complete(true);
      await write;
      expect(completed, isTrue);
      expect(cubit.state, TrainingsLoaded([training]));
    });

    test('updateTraining reports a failed backup of a saved change', () async {
      when(
        () => fileService.backupDatabase(any()),
      ).thenAnswer((_) async => false);
      final states = <TrainingState>[];
      final subscription = cubit.stream.listen(states.add);

      bool? completed;
      await cubit.updateTraining(
        training,
        onComplete: (success) => completed = success,
      );
      await Future<void>.delayed(Duration.zero);

      expect(completed, isFalse);
      expect(
        states.whereType<TrainingsError>().single.message,
        contains('saved locally'),
      );
      expect(cubit.state, TrainingsLoaded([training]));
      await subscription.cancel();
    });

    test('removeTraining reports whether its backup succeeded', () async {
      when(
        () => repository.deleteTraining(training.id!),
      ).thenAnswer((_) async => true);
      when(
        () => fileService.backupDatabase(any()),
      ).thenAnswer((_) async => false);

      bool? backedUp;
      await cubit.removeTraining(
        training.id!,
        onBackedUp: (ok) => backedUp = ok,
      );

      expect(backedUp, isFalse);
      expect(cubit.state, TrainingsLoaded([training]));
    });

    test(
      'removeTraining reloads without a backup if nothing was deleted',
      () async {
        when(
          () => repository.deleteTraining(training.id!),
        ).thenAnswer((_) async => false);

        bool? backedUp;
        await cubit.removeTraining(
          training.id!,
          onBackedUp: (ok) => backedUp = ok,
        );

        expect(backedUp, isNull);
        expect(cubit.state, TrainingsLoaded([training]));
        verifyNever(() => fileService.backupDatabase(any()));
      },
    );

    test('removeTraining reloads the list if the delete fails', () async {
      when(
        () => repository.deleteTraining(training.id!),
      ).thenThrow(StateError('locked'));

      await cubit.removeTraining(training.id!);

      expect(cubit.state, TrainingsLoaded([training]));
      verifyNever(() => fileService.backupDatabase(any()));
    });
  });
}
