import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/training/trainings_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitsanny/l10n/app_localizations.dart';

class _TestTrainingCubit extends Cubit<TrainingState> implements TrainingCubit {
  _TestTrainingCubit(List<Training> trainings)
    : super(TrainingsLoaded(trainings));

  int? removedId;

  @override
  Future<void> removeTraining(int id, {Function(bool)? onBackedUp}) async {
    removedId = id;
  }

  @override
  Future<void> loadTrainings() async {}

  @override
  void startNewTraining(Training training) {}

  @override
  Future<void> addTraining(
    Training training, {
    Function(bool)? onComplete,
  }) async {}

  @override
  Future<void> updateTraining(
    Training training, {
    Function(bool)? onComplete,
  }) async {}

  @override
  void addExerciseToNewTraining(Exercise exercise) {}

  @override
  void changeExerciseInNewTraining(int index, int exerciseNameId) {}
}

Widget _view(_TestTrainingCubit cubit) {
  return BlocProvider<TrainingCubit>.value(
    value: cubit,
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      home: const Scaffold(body: TrainingsView()),
    ),
  );
}

void main() {
  const training = Training(id: 3, title: 'Morning', exercises: []);

  testWidgets(
    'swipe to delete asks for confirmation and keeps item on Cancel',
    (tester) async {
      final cubit = _TestTrainingCubit([training]);
      await tester.pumpWidget(_view(cubit));

      await tester.drag(find.text('Morning'), const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(find.text('Delete training?'), findsOneWidget);
      expect(
        find.textContaining('its workout history will be permanently deleted'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Delete training?'), findsNothing);
      expect(find.text('Morning'), findsOneWidget);
      expect(cubit.removedId, isNull);
    },
  );

  testWidgets('swipe to delete removes training after confirmation', (
    tester,
  ) async {
    final cubit = _TestTrainingCubit([training]);
    await tester.pumpWidget(_view(cubit));

    await tester.drag(find.text('Morning'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(cubit.removedId, 3);
  });
}
