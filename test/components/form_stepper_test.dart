import 'package:fitsanny/components/form_stepper.dart';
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
    expect(find.text('Invalid number'), findsOneWidget);
  });

  testWidgets('integer fields enforce their minimum while typing', (
    tester,
  ) async {
    final formKey = GlobalKey<FormBuilderState>();

    await tester.pumpWidget(
      MaterialApp(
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
}
