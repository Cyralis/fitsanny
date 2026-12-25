import 'package:bloc_test/bloc_test.dart';
import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/log/log_cubit.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/recent_exercise.dart';
import 'package:fitsanny/pages/logger/add_exercise_page.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _LogCubit extends MockCubit<LogState> implements LogCubit {}

class _ExerciseNameCubit extends MockCubit<ExerciseNamesState>
    implements ExerciseNameCubit {}

void main() {
  late _LogCubit log;
  late _ExerciseNameCubit names;
  ExerciseName? picked;

  setUp(() {
    picked = null;
    log = _LogCubit();
    when(() => log.getRecentExercises()).thenAnswer(
      (_) async => [
        RecentExercise(
          exerciseNameId: 3,
          name: 'Face pull',
          lastReps: 15,
          lastKgs: 20,
          lastDate: DateTime(2026, 12, 22),
        ),
        RecentExercise(
          exerciseNameId: 2,
          name: 'Dips',
          lastReps: 12,
          lastKgs: 0,
          lastDate: DateTime(2026, 12, 15),
        ),
      ],
    );
    names = _ExerciseNameCubit();
    when(() => names.state).thenReturn(
      const ExerciseNamesLoaded([
        ExerciseName(id: 1, name: 'Deadlift'),
        ExerciseName(id: 2, name: 'Dips'),
        ExerciseName(id: 3, name: 'Face pull'),
      ]),
    );
    when(names.loadExerciseNames).thenAnswer((_) async {});
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<LogCubit>.value(value: log),
          BlocProvider<ExerciseNameCubit>.value(value: names),
        ],
        child: MaterialApp(
          theme: appTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async =>
                    picked = await Navigator.of(context).push<ExerciseName>(
                      MaterialPageRoute(
                        builder: (_) => const AddExercisePage(),
                      ),
                    ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('lists recent exercises first, then every exercise', (
    tester,
  ) async {
    await pump(tester);

    final recent = tester.getTopLeft(find.text('Recent'));
    final all = tester.getTopLeft(find.text('All exercises'));
    expect(recent.dy, lessThan(all.dy));
    expect(
      find.text('Last time 20 kg × 15 reps · Dec 22, 2026'),
      findsOneWidget,
    );
    // No weight for a bodyweight exercise.
    expect(find.text('Last time 12 reps · Dec 15, 2026'), findsOneWidget);
    // The full list is alphabetical and repeats the recent ones.
    final titles = [
      for (final name in ['Deadlift', 'Dips', 'Face pull'])
        tester.getTopLeft(find.text(name).last).dy,
    ];
    expect(titles, [...titles]..sort());
    expect(find.text('Face pull'), findsNWidgets(2));
    expect(find.text('Create exercise'), findsOneWidget);
  });

  testWidgets('searching lists matches only and hides recent', (tester) async {
    await pump(tester);

    await tester.enterText(find.byType(TextField), 'dea');
    await tester.pumpAndSettle();

    expect(find.text('Recent'), findsNothing);
    expect(find.text('Deadlift'), findsOneWidget);
    expect(find.text('Dips'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No exercises found'), findsOneWidget);
  });

  testWidgets('tapping an exercise closes the page with it', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Deadlift'));
    await tester.pumpAndSettle();

    expect(picked, const ExerciseName(id: 1, name: 'Deadlift'));
    expect(find.byType(AddExercisePage), findsNothing);
  });
}
