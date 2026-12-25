import 'dart:ui' show SemanticsAction;

import 'package:fitsanny/components/form_stepper.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('FormStepper registers its initial values with FormBuilder', (
    tester,
  ) async {
    final formKey = GlobalKey<FormBuilderState>();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FormBuilder(
            key: formKey,
            child: Column(
              children: const [
                FormStepper(name: 'kgs', label: 'kgs', initialValue: 25.5),
                FormStepper(
                  name: 'reps',
                  label: 'reps',
                  initialValue: 8,
                  isInteger: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(formKey.currentState!.saveAndValidate(), isTrue);
    expect(formKey.currentState!.value, {'kgs': 25.5, 'reps': 8});
  });

  testWidgets('clearing a numeric field invalidates its FormBuilder value', (
    tester,
  ) async {
    final formKey = GlobalKey<FormBuilderState>();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FormBuilder(
            key: formKey,
            child: const FormStepper(
              name: 'kgs',
              label: 'kgs',
              initialValue: 25.5,
            ),
          ),
        ),
      ),
    );

    final kgsField = find.byWidgetPredicate(
      (widget) => widget is TextField && widget.controller?.text == '25.5',
    );
    await tester.enterText(kgsField, '');

    expect(formKey.currentState!.saveAndValidate(), isFalse);
    await tester.pump();
    expect(formKey.currentState!.value['kgs'], isNull);
    expect(find.text('Enter a valid number'), findsOneWidget);
  });

  testWidgets('integer fields enforce their minimum while typing', (
    tester,
  ) async {
    final formKey = GlobalKey<FormBuilderState>();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FormBuilder(
            key: formKey,
            child: const FormStepper(
              name: 'sets',
              label: 'Sets',
              initialValue: 3,
              isInteger: true,
              minValue: 1,
              showStepperButtons: false,
            ),
          ),
        ),
      ),
    );

    final setsField = find.byWidgetPredicate(
      (widget) => widget is TextField && widget.controller?.text == '3',
    );
    await tester.enterText(setsField, '0');

    expect(formKey.currentState!.saveAndValidate(), isFalse);
    expect(formKey.currentState!.value['sets'], isNull);
  });

  testWidgets('plus and minus move by one and stop at the minimum', (
    tester,
  ) async {
    final formKey = GlobalKey<FormBuilderState>();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FormBuilder(
            key: formKey,
            child: const FormStepper(
              name: 'kgs',
              label: 'Weight (kg)',
              initialValue: 1,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Increase'));
    await tester.pump();
    expect(formKey.currentState!.instantValue['kgs'], 2);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('Decrease'));
      await tester.pump();
    }
    expect(formKey.currentState!.instantValue['kgs'], 0);
  });

  testWidgets('whole weights hide the .0 and typed halves are kept', (
    tester,
  ) async {
    final formKey = GlobalKey<FormBuilderState>();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FormBuilder(
            key: formKey,
            child: const FormStepper(
              name: 'kgs',
              label: 'Weight (kg)',
              initialValue: 57.0,
            ),
          ),
        ),
      ),
    );
    expect(find.text('57'), findsOneWidget);

    // One key at a time, as on a number pad.
    final field = tester.widget<TextField>(find.byType(TextField));
    for (final separator in ['.', ',']) {
      await tester.enterText(find.byType(TextField), '');
      for (final key in ['4', '2', separator, '5']) {
        tester.testTextInput.enterText('${field.controller!.text}$key');
        await tester.pump();
      }
      expect(formKey.currentState!.instantValue['kgs'], 42.5);
    }

    await tester.tap(find.byTooltip('Increase'));
    await tester.pump();
    expect(find.text('43.5'), findsOneWidget);
  });

  testWidgets('a tap selects the whole value so typing replaces it', (
    tester,
  ) async {
    final formKey = GlobalKey<FormBuilderState>();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FormBuilder(
            key: formKey,
            child: const FormStepper(
              name: 'kgs',
              label: 'Weight (kg)',
              initialValue: 62.5,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(
      field.controller!.selection,
      const TextSelection(baseOffset: 0, extentOffset: 4),
    );
  });

  testWidgets('a value set from outside is shown and typing is not notified', (
    tester,
  ) async {
    final formKey = GlobalKey<FormBuilderState>();
    final changes = <num?>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FormBuilder(
            key: formKey,
            child: FormStepper(
              name: 'kgs',
              label: 'Weight (kg)',
              initialValue: 20,
              onUserChanged: changes.add,
            ),
          ),
        ),
      ),
    );

    formKey.currentState!.fields['kgs']!.didChange(62.5);
    await tester.pump();
    expect(find.text('62.5'), findsOneWidget);
    expect(changes, isEmpty);

    await tester.tap(find.byTooltip('Increase'));
    await tester.pump();
    expect(find.text('63.5'), findsOneWidget);
    expect(changes, [63.5]);
  });

  testWidgets('a hidden label is still announced', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: FormBuilder(
            child: FormStepper(
              name: 'reps',
              label: 'Reps, set 2',
              isInteger: true,
              showLabel: false,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Reps, set 2'), findsNothing);
    expect(find.bySemanticsLabel('Reps, set 2'), findsOneWidget);
    handle.dispose();
  });

  group('hold to repeat', () {
    Future<List<num?>> pumpStepper(
      WidgetTester tester, {
      required num initialValue,
      bool isInteger = false,
    }) async {
      final changes = <num?>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: FormBuilder(
              child: FormStepper(
                name: 'field',
                label: 'Field',
                initialValue: initialValue,
                isInteger: isInteger,
                onUserChanged: changes.add,
              ),
            ),
          ),
        ),
      );
      return changes;
    }

    Future<TestGesture> press(WidgetTester tester, String tooltip) =>
        tester.startGesture(tester.getCenter(find.byTooltip(tooltip)));

    testWidgets('a weight steps at once, after 350 ms, then 8 a second, then '
        '16 a second after 1.2 s', (tester) async {
      final changes = await pumpStepper(tester, initialValue: 0);
      final gesture = await press(tester, 'Increase');
      // The press steps at once.
      expect(changes, [1]);

      await tester.pump(const Duration(milliseconds: 340));
      expect(changes.length, 1);
      // First repeat at 350 ms.
      await tester.pump(const Duration(milliseconds: 20));
      expect(changes.length, 2);

      // Repeats at 475, 600, ... 1100 ms: 8 a second.
      await tester.pump(const Duration(milliseconds: 640)); // 1000 ms
      expect(changes.length, 1 + 6);
      await tester.pump(const Duration(milliseconds: 100)); // 1100 ms
      expect(changes.length, 1 + 7);

      // 16 a second once 1.2 s have passed: 1225, then every 62.5 ms.
      await tester.pump(const Duration(milliseconds: 900)); // 2000 ms
      expect(changes.length, 1 + 8 + 12);

      await gesture.up();
      await tester.pump(const Duration(seconds: 1));
      expect(changes.length, 1 + 8 + 12, reason: 'no step after release');
      // A press and its release are one tap: the tap must not step again.
      expect(changes.last, 21);
    });

    testWidgets('reps step 6 a second, not 8', (tester) async {
      final changes = await pumpStepper(
        tester,
        initialValue: 0,
        isInteger: true,
      );
      final gesture = await press(tester, 'Increase');
      await tester.pump(const Duration(milliseconds: 1000));
      // Steps at 0, 350, 517, 683, 850 and 1017 ms.
      expect(changes.length, 5);
      await gesture.up();
    });

    testWidgets('a quick tap steps once, and so does a tap that ends a hold', (
      tester,
    ) async {
      final changes = await pumpStepper(tester, initialValue: 5);
      await tester.tap(find.byTooltip('Increase'));
      await tester.pump(const Duration(seconds: 1));
      expect(changes, [6]);
    });

    testWidgets('holding minus stops at 0', (tester) async {
      final changes = await pumpStepper(
        tester,
        initialValue: 2,
        isInteger: true,
      );
      final gesture = await press(tester, 'Decrease');
      await tester.pump(const Duration(seconds: 3));
      expect(changes.last, 0);
      expect(changes, [1, 0]);
      await gesture.up();
    });

    testWidgets('leaving the button ends the hold', (tester) async {
      final changes = await pumpStepper(tester, initialValue: 0);
      final gesture = await press(tester, 'Increase');
      await tester.pump(const Duration(milliseconds: 500));
      final steps = changes.length;
      await gesture.moveBy(const Offset(0, -200));
      await tester.pump(const Duration(seconds: 1));
      expect(changes.length, steps);
      await gesture.up();
    });

    testWidgets('the field can be increased and decreased by assistive '
        'technology', (tester) async {
      final handle = tester.ensureSemantics();
      final changes = await pumpStepper(tester, initialValue: 62.5);

      final field = find.byType(TextField);
      final data = tester.getSemantics(field).getSemanticsData();
      expect(data.hasAction(SemanticsAction.increase), isTrue);
      expect(data.hasAction(SemanticsAction.decrease), isTrue);
      expect(data.value, '62.5');

      tester.semantics.increase(
        find.semantics.byAction(SemanticsAction.increase),
      );
      await tester.pump();
      expect(changes, [63.5]);
      expect(tester.getSemantics(field).value, '63.5');
      tester.semantics.decrease(
        find.semantics.byAction(SemanticsAction.decrease),
      );
      await tester.pump();
      expect(changes, [63.5, 62.5]);
      handle.dispose();
    });
  });
}
