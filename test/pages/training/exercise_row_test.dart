import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/training/exercise_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestTrainingCubit extends Cubit<TrainingState> implements TrainingCubit {
  _TestTrainingCubit(Training training)
    : super(NewTraining(training: training));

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
  void startNewTraining(Training training) {
    emit(NewTraining(training: training));
  }

  @override
  void addExerciseToNewTraining(Exercise exercise) {}

  @override
  void changeExerciseInNewTraining(int index, int exerciseNameId) {}

  @override
  Future<void> loadTrainings() async {}

  @override
  Future<void> removeTraining(int id, {Function(bool)? onBackedUp}) async {}
}

class _TestExerciseNameCubit extends Cubit<ExerciseNamesState>
    implements ExerciseNameCubit {
  _TestExerciseNameCubit()
    : super(const ExerciseNamesLoaded([ExerciseName(id: 7, name: 'Squat')]));

  @override
  Future<void> loadExerciseNames() async {}

  @override
  Future<void> addExerciseName(
    String name, {
    Function(int)? onComplete,
    Function()? onBackupFailed,
  }) async {}
}

Widget _row(
  _TestTrainingCubit trainingCubit,
  _TestExerciseNameCubit exerciseNameCubit,
  VoidCallback onDelete,
) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<TrainingCubit>.value(value: trainingCubit),
      BlocProvider<ExerciseNameCubit>.value(value: exerciseNameCubit),
    ],
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      home: Scaffold(
        body: FormBuilder(
          child: ListView(
            children: [
              ExerciseRow(exerciseIndex: 0, fieldId: 1, onDelete: onDelete),
            ],
          ),
        ),
      ),
    ),
  );
}

Finder _dialogButton(String label) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(label));

void main() {
  final training = Training(
    title: 'Strength',
    exercises: [Exercise(exerciseNameId: 7, reps: 8, kgs: 25.0)],
  );

  testWidgets('cancelling the delete confirmation keeps the exercise', (
    tester,
  ) async {
    var deleteCalls = 0;
    await tester.pumpWidget(
      _row(
        _TestTrainingCubit(training),
        _TestExerciseNameCubit(),
        () => deleteCalls++,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Delete exercise?'), findsOneWidget);

    await tester.tap(_dialogButton('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(deleteCalls, 0);
    expect(find.text('Exercise 1'), findsOneWidget);
  });

  testWidgets('confirming the delete confirmation deletes the exercise', (
    tester,
  ) async {
    var deleteCalls = 0;
    await tester.pumpWidget(
      _row(
        _TestTrainingCubit(training),
        _TestExerciseNameCubit(),
        () => deleteCalls++,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(_dialogButton('Delete'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(deleteCalls, 1);
  });
}
