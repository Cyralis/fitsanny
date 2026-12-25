import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_cubit.dart';
import 'package:fitsanny/components/app_dropdown.dart';
import 'package:fitsanny/components/form_builder_exercise_search.dart';
import 'package:fitsanny/components/form_stepper.dart';
import 'package:fitsanny/components/labeled_field.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:go_router/go_router.dart';

/// Add or edit a goal. A pushed page: the form has more fields than a dialog
/// holds, and the main action stays within thumb reach at the bottom.
class GoalFormPage extends StatefulWidget {
  /// The goal to edit, or null to add a new one.
  final Goal? goal;

  const GoalFormPage({super.key, this.goal});

  @override
  State<GoalFormPage> createState() => _GoalFormPageState();
}

class _GoalFormPageState extends State<GoalFormPage> {
  final _formKey = GlobalKey<FormBuilderState>();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    context.read<ExerciseNameCubit>().loadExerciseNames();
  }

  Future<void> _save() async {
    // Moves focus to the first invalid field and shows its sentence.
    if (!(_formKey.currentState?.saveAndValidate() ?? false) || _saving) {
      return;
    }
    HapticFeedback.mediumImpact();
    final values = _formKey.currentState!.value;
    final goal = Goal(
      id: widget.goal?.id,
      exerciseId: values['exercise_id'],
      reps: (values['reps'] as num).toInt(),
      kgs: (values['kgs'] as num).toDouble(),
      type: values['target_type'],
    );
    setState(() => _saving = true);
    final cubit = context.read<GoalCubit>();
    // Wait for the write and its backup before leaving the page.
    if (widget.goal == null) {
      await cubit.addGoal(goal);
    } else {
      await cubit.updateGoal(goal);
    }
    if (mounted) context.pop();
  }

  Future<void> _confirmDelete() async {
    final goal = widget.goal!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext)!;
        return AlertDialog(
          title: Text(l10n.confirmDeleteGoalTitle),
          content: Text(l10n.confirmDeleteGoalMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () {
                HapticFeedback.mediumImpact();
                Navigator.pop(dialogContext, true);
              },
              child: Text(l10n.delete),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    await context.read<GoalCubit>().deleteGoal(goal.id!);
    if (!mounted) return;
    // The goal's detail page below this one is gone too. Opened from
    // Profile > Goals, go back to that list; otherwise show the Goals tab.
    final router = GoRouter.of(context);
    final matches = router.routerDelegate.currentConfiguration.matches;
    final list = matches.lastIndexWhere(
      (match) => match.matchedLocation == '/profile/goals',
    );
    if (list == -1) {
      router.go('/goals');
      return;
    }
    for (var i = matches.length - 1; i > list; i--) {
      router.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final goal = widget.goal;
    return Scaffold(
      appBar: AppBar(
        title: Text(goal == null ? l10n.addGoalTitle : l10n.editGoalTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: FormBuilder(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              BlocBuilder<ExerciseNameCubit, ExerciseNamesState>(
                builder: (context, state) {
                  if (state is ExerciseNamesLoaded) {
                    return FormBuilderExerciseSearch(
                      name: 'exercise_id',
                      initialValue: goal?.exerciseId,
                      labelText: l10n.exerciseLabel,
                      items: state.exerciseNames,
                      validator: (value) =>
                          value == null ? l10n.selectExercise : null,
                    );
                  }
                  return const Center(child: CircularProgressIndicator());
                },
              ),
              LabeledField(
                label: l10n.goalTypeLabel,
                child: FormBuilderField<GoalType>(
                  name: 'target_type',
                  initialValue: goal?.type ?? GoalType.weight,
                  builder: (field) => AppDropdown<GoalType>(
                    value: field.value,
                    items: {
                      GoalType.weight: l10n.goalTypeWeight,
                      GoalType.reps: l10n.goalTypeReps,
                    },
                    onChanged: field.didChange,
                  ),
                ),
              ),
              FormStepper(
                name: 'kgs',
                label: l10n.targetKgsLabel,
                initialValue: goal?.kgs ?? 20.0,
                // 0 kg = free weight; the stepper allows 0 and clamps at it.
                minValue: 0,
                errorText: l10n.goalWeightError,
              ),
              FormStepper(
                name: 'reps',
                label: l10n.targetRepsLabel,
                initialValue: goal?.reps.toDouble() ?? 10,
                isInteger: true,
                errorText: l10n.goalRepsError,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                if (goal != null)
                  OutlinedButton(
                    onPressed: _confirmDelete,
                    child: Text(l10n.deleteGoal),
                  ),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(l10n.save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
