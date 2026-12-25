import 'package:fitsanny/bloc/log/log_cubit.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/model/log.dart';
import 'package:fitsanny/model/set.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/logger/logger_cubit.dart';
import 'package:fitsanny/pages/logger/logger_details.dart';
import 'package:fitsanny/pages/logger/logger_dock.dart';
import 'package:fitsanny/pages/logger/logger_set_row.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'logger_details_test.dart' show FakeLogCubit, FakeLoggerCubit;

Training _training() => Training(
  id: 1,
  title: 'Legs',
  exercises: [
    Exercise(
      id: 1,
      exerciseNameId: 1,
      exerciseName: 'Squat',
      reps: 5,
      kgs: 20,
      plannedSets: 3,
    ),
  ],
);

/// A home page that opens the log screen, so there is a page to go back to.
/// [clock] is what the lockouts read.
Future<FakeLogCubit> _pumpLog(
  WidgetTester tester, {
  required DateTime Function() clock,
}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final logCubit = FakeLogCubit(LogInitial());
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<LoggerCubit>.value(
          value: FakeLoggerCubit(ChosenTraining(training: _training())),
        ),
        BlocProvider<LogCubit>.value(value: logCubit),
      ],
      child: MaterialApp(
        theme: appTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LoggerDetails(now: clock),
                ),
              ),
              child: const Text('Open log'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open log'));
  await tester.pumpAndSettle();
  return logCubit;
}

void main() {
  testWidgets('Log set ignores taps for 250 ms, Save log for 500 ms', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 25, 12);
    final logCubit = await _pumpLog(tester, clock: () => now);
    void advance(int ms) => now = now.add(Duration(milliseconds: ms));

    // Set 1 is logged; a second tap 100 ms later lands on Log set 2 and is
    // ignored.
    await tester.tap(find.text('Log set 1'));
    await tester.pumpAndSettle();
    expect(_loggedCount(tester), 1);
    advance(100);
    await tester.tap(find.text('Log set 2'));
    await tester.pumpAndSettle();
    expect(_loggedCount(tester), 1);

    // A 3 taps/s rhythm passes (the lock ran out at 250 ms).
    advance(233); // 333 ms after the first tap
    await tester.tap(find.text('Log set 2'));
    await tester.pumpAndSettle();
    expect(_loggedCount(tester), 2);

    advance(333);
    await tester.tap(find.text('Log set 3'));
    await tester.pumpAndSettle();

    // The dock is Save log now, with a check, never dimmed.
    expect(find.text('All 3 sets logged'), findsOneWidget);
    final save = find.widgetWithText(FilledButton, 'Save log');
    expect(save, findsOneWidget);
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    expect(
      find.descendant(of: save, matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
    // Every segment of the progress line is filled.
    final dock = tester.widget<LoggerDock>(find.byType(LoggerDock));
    expect(dock.segments.expand((e) => e), everyElement(isTrue));
    expect(dock.logged, dock.total);

    // 250 ms is not enough for Save log; 500 ms is.
    advance(300);
    await tester.tap(save);
    await tester.pump();
    expect(logCubit.savedLogs, isNull);

    advance(250); // 550 ms after the last Log set
    await tester.tap(save);
    await tester.pump();
    expect(logCubit.savedLogs!.single.sets, hasLength(3));
  });

  testWidgets('back leaves at once while no set is logged', (tester) async {
    await _pumpLog(tester, clock: DateTime.now);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('Discard this log?'), findsNothing);
    expect(find.text('Open log'), findsOneWidget);
  });

  testWidgets('back with a logged set asks before discarding', (tester) async {
    var now = DateTime(2026, 12, 25, 12);
    await _pumpLog(tester, clock: () => now);
    await tester.tap(find.text('Log set 1'));
    await tester.pumpAndSettle();

    // Back: the dialog opens, and Keep logging is the default.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Discard this log?'), findsOneWidget);
    expect(
      find.text(
        '1 logged set will be lost. Keep logging to continue where you left '
        'off.',
      ),
      findsOneWidget,
    );
    final keep = find.widgetWithText(FilledButton, 'Keep logging');
    expect(tester.widget<FilledButton>(keep).autofocus, isTrue);
    expect(find.widgetWithText(TextButton, 'Discard'), findsOneWidget);

    // Keep logging stays on the log, with the set still logged.
    await tester.tap(keep);
    await tester.pumpAndSettle();
    expect(find.text('Discard this log?'), findsNothing);
    expect(_loggedCount(tester), 1);

    // Tapping outside the dialog counts as Keep logging.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Discard this log?'), findsNothing);
    expect(_loggedCount(tester), 1);

    // Discard leaves.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Open log'), findsOneWidget);
  });

  testWidgets('the Undo snackbar does not outlive the screen', (tester) async {
    await _pumpLog(tester, clock: DateTime.now);

    await tester.tap(find.text('+ Set'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('Open log'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('removing a set in an edited log keeps the discard count right', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 25, 12);
    DateTime clock() => now = now.add(const Duration(seconds: 1));
    final logCubit = FakeLogCubit(LogInitial());
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<LoggerCubit>.value(
            value: FakeLoggerCubit(ChosenTraining(training: _training())),
          ),
          BlocProvider<LogCubit>.value(value: logCubit),
        ],
        child: MaterialApp(
          theme: appTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LoggerDetails(
                      now: clock,
                      logToEdit: Log(
                        id: 1,
                        trainingId: 1,
                        sets: [
                          for (var i = 0; i < 3; i++)
                            Set(exerciseId: 1, reps: 5, kgs: 20),
                        ],
                        createdAt: DateTime(2026),
                      ),
                    ),
                  ),
                ),
                child: const Text('Open log'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open log'));
    await tester.pumpAndSettle();

    // Set 1 is marked as not logged and removed: the saved sets 2 and 3 are
    // sets 1 and 2 now.
    await tester.tap(find.byType(LoggerSetRow).at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark as not logged'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove set 1'));
    await tester.pumpAndSettle();
    expect(find.byType(LoggerSetRow), findsNWidgets(2));

    // A set added and logged now is the only one the screen would lose.
    await tester.tap(find.text('+ Set'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log set 3'));
    await tester.pumpAndSettle();
    expect(_loggedCount(tester), 3);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Discard this log?'), findsOneWidget);
    expect(
      find.text(
        '1 logged set will be lost. Keep logging to continue where you left '
        'off.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Save in the app bar saves without asking', (tester) async {
    var now = DateTime(2026, 12, 25, 12);
    final logCubit = await _pumpLog(tester, clock: () => now);
    await tester.tap(find.text('Log set 1'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Discard this log?'), findsNothing);
    expect(logCubit.savedLogs!.single.sets, hasLength(3));
  });
}

/// How many sets the dock counts as logged (it has no text counter).
int _loggedCount(WidgetTester tester) =>
    tester.widget<LoggerDock>(find.byType(LoggerDock)).logged;
