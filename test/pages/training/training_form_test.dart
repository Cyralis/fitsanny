import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/training/training_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitsanny/l10n/app_localizations.dart';

class _TestTrainingCubit extends Cubit<TrainingState> implements TrainingCubit {
  _TestTrainingCubit(Training training)
    : super(NewTraining(training: training));

  Training? savedTraining;

  @override
  Future<void> addTraining(
    Training training, {
    Function(bool)? onComplete,
  }) async {
    savedTraining = training;
  }

  @override
  Future<void> updateTraining(
    Training training, {
    Function(bool)? onComplete,
  }) async {
    savedTraining = training;
  }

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

Widget _form(
  _TestTrainingCubit trainingCubit,
  _TestExerciseNameCubit exerciseNameCubit,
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
      home: const TrainingForm(),
    ),
  );
}

Finder _textFieldWithValue(String value) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.controller?.text == value,
  skipOffstage: false,
);

void main() {
  testWidgets('TrainingForm saves edited reps and weights from FormBuilder', (
    tester,
  ) async {
    final exerciseNameCubit = _TestExerciseNameCubit();
    final trainingCubit = _TestTrainingCubit(
      Training(
        title: 'Strength',
        exercises: [
          Exercise(exerciseNameId: 7, reps: 8, kgs: 25.0, plannedSets: 2),
        ],
      ),
    );

    await tester.pumpWidget(_form(trainingCubit, exerciseNameCubit));
    await tester.pumpAndSettle();

    await tester.enterText(_textFieldWithValue('25'), '42.5');
    await tester.enterText(_textFieldWithValue('8'), '12');
    await tester.enterText(_textFieldWithValue('2'), '4');
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(trainingCubit.savedTraining!.exercises.single.kgs, 42.5);
    expect(trainingCubit.savedTraining!.exercises.single.reps, 12);
    expect(trainingCubit.savedTraining!.exercises.single.plannedSets, 4);
  });

  testWidgets('TrainingForm shows an inline error for an unnamed exercise', (
    tester,
  ) async {
    final exerciseNameCubit = _TestExerciseNameCubit();
    final trainingCubit = _TestTrainingCubit(
      Training(
        title: 'Strength',
        exercises: [Exercise(exerciseNameId: 0, reps: 8, kgs: 25.0)],
      ),
    );

    await tester.pumpWidget(_form(trainingCubit, exerciseNameCubit));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pump();

    // The hint and the error below it.
    expect(find.text('Choose an exercise'), findsNWidgets(2));
    expect(trainingCubit.savedTraining, isNull);
  });

  testWidgets('deleting an exercise keeps remaining values aligned', (
    tester,
  ) async {
    final exerciseNameCubit = _TestExerciseNameCubit();
    final trainingCubit = _TestTrainingCubit(
      Training(
        title: 'Strength',
        exercises: [
          Exercise(exerciseNameId: 7, reps: 8, kgs: 25.0),
          Exercise(exerciseNameId: 7, reps: 12, kgs: 50.0),
        ],
      ),
    );

    await tester.pumpWidget(_form(trainingCubit, exerciseNameCubit));
    await tester.pumpAndSettle();

    await tester.enterText(_textFieldWithValue('50'), '62.5');
    await tester.enterText(_textFieldWithValue('12'), '15');
    await tester.pumpAndSettle();
    final firstDeleteButton = find.byIcon(Icons.delete_outline).first;
    await tester.ensureVisible(firstDeleteButton);
    await tester.pumpAndSettle();
    await tester.tap(firstDeleteButton);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(trainingCubit.savedTraining!.exercises, hasLength(1));
    expect(trainingCubit.savedTraining!.exercises.single.reps, 15);
    expect(trainingCubit.savedTraining!.exercises.single.kgs, 62.5);
  });

  testWidgets('TrainingForm saves a reordered exercise list', (tester) async {
    final exerciseNameCubit = _TestExerciseNameCubit();
    final trainingCubit = _TestTrainingCubit(
      Training(
        title: 'Strength',
        exercises: [
          Exercise(id: 101, exerciseNameId: 7, reps: 8, kgs: 25.0),
          Exercise(id: 102, exerciseNameId: 7, reps: 12, kgs: 50.0),
        ],
      ),
    );

    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_form(trainingCubit, exerciseNameCubit));
    await tester.pumpAndSettle();
    await tester.enterText(_textFieldWithValue('50'), '65.0');
    await tester.enterText(_textFieldWithValue('12'), '14');
    await tester.pumpAndSettle();

    final handles = find.byType(ReorderableDragStartListener);
    final start = tester.getCenter(handles.at(0));
    final target = tester.getCenter(handles.at(1));
    await tester.timedDrag(
      handles.at(0),
      Offset(0, target.dy - start.dy + 50),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();

    final savedExercises = trainingCubit.savedTraining!.exercises;
    expect(savedExercises.map((exercise) => exercise.id), [102, 101]);
    expect(savedExercises.first.kgs, 65.0);
    expect(savedExercises.first.reps, 14);
    expect(savedExercises.last.kgs, 25.0);
    expect(savedExercises.last.reps, 8);
  });
}
