import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/components/labeled_field.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';

/// Dialog that creates an exercise and hands its id to [onComplete].
class ExerciseForm extends StatelessWidget {
  final Function(int)? onComplete;
  final _formKey = GlobalKey<FormBuilderState>();

  ExerciseForm({super.key, this.onComplete});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<ExerciseNameCubit, ExerciseNamesState>(
      builder: (context, state) {
        final loaded = state is ExerciseNamesLoaded;
        return AlertDialog(
          scrollable: true,
          title: Text(l10n.newExerciseTitle),
          content: loaded
              ? FormBuilder(
                  key: _formKey,
                  child: LabeledField(
                    label: l10n.exerciseNameLabel,
                    child: FormBuilderTextField(name: 'exercise_name'),
                  ),
                )
              : Text(l10n.loading),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: !loaded
                  ? null
                  : () {
                      final name =
                          _formKey
                              .currentState
                              ?.fields['exercise_name']
                              ?.value ??
                          '';
                      if (name.isNotEmpty) {
                        // Captured before the dialog closes, so the warning outlives it.
                        final messenger = ScaffoldMessenger.of(context);
                        context.read<ExerciseNameCubit>().addExerciseName(
                          name,
                          onComplete: (id) {
                            // propagate to optional callback passed by caller
                            onComplete?.call(id);
                          },
                          onBackupFailed: () {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(l10n.exerciseSavedBackupFailed),
                              ),
                            );
                          },
                        );
                        Navigator.pop(
                          context,
                        ); // Bloc handles refresh automatically
                      }
                    },
              child: Text(l10n.save),
            ),
          ],
        );
      },
    );
  }
}
