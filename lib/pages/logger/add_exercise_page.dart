import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/log/log_cubit.dart';
import 'package:fitsanny/components/labeled_field.dart';
import 'package:fitsanny/components/list_card.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/recent_exercise.dart';
import 'package:fitsanny/pages/training/exercise_form.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Pick an exercise to add to the log in progress: recent ones first, then
/// every exercise. Pops with the chosen [ExerciseName].
class AddExercisePage extends StatefulWidget {
  const AddExercisePage({super.key});

  @override
  State<AddExercisePage> createState() => _AddExercisePageState();
}

class _AddExercisePageState extends State<AddExercisePage> {
  final TextEditingController _search = TextEditingController();
  List<RecentExercise> _recent = const [];

  @override
  void initState() {
    super.initState();
    context.read<ExerciseNameCubit>().loadExerciseNames();
    _loadRecent();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    final recent = await context.read<LogCubit>().getRecentExercises();
    if (mounted) setState(() => _recent = recent);
  }

  void _pick(ExerciseName exercise) {
    HapticFeedback.selectionClick();
    Navigator.pop(context, exercise);
  }

  void _create() {
    showDialog<void>(
      context: context,
      builder: (_) => ExerciseForm(
        onComplete: (id) {
          final state = context.read<ExerciseNameCubit>().state;
          if (!mounted || state is! ExerciseNamesLoaded) return;
          final created = state.exerciseNames.where((e) => e.id == id);
          if (created.isNotEmpty) Navigator.pop(context, created.first);
        },
      ),
    );
  }

  String _lastTime(AppLocalizations l10n, RecentExercise exercise) {
    final date = exercise.lastDate == null
        ? ''
        : DateFormat.yMMMd(
            Localizations.localeOf(context).toString(),
          ).format(exercise.lastDate!);
    final kgs = exercise.lastKgs;
    return kgs == 0
        ? l10n.lastTimeReps(exercise.lastReps, date)
        : l10n.lastTimeSet(
            kgs == kgs.truncate() ? '${kgs.toInt()}' : kgs.toStringAsFixed(1),
            exercise.lastReps,
            date,
          );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final query = _search.text.trim().toLowerCase();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.addExercise)),
      body: BlocBuilder<ExerciseNameCubit, ExerciseNamesState>(
        builder: (context, state) {
          if (state is! ExerciseNamesLoaded) {
            return const Center(child: CircularProgressIndicator());
          }
          final all =
              state.exerciseNames
                  .where((e) => e.name.toLowerCase().contains(query))
                  .toList()
                ..sort(
                  (a, b) =>
                      a.name.toLowerCase().compareTo(b.name.toLowerCase()),
                );
          final namesById = {for (final e in state.exerciseNames) e.id: e};
          // Recent shows while the search is empty; a search lists matches only.
          final recent = query.isEmpty
              ? [
                  for (final r in _recent)
                    if (namesById.containsKey(r.exerciseNameId)) r,
                ]
              : <RecentExercise>[];
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              LabeledField(
                label: l10n.exerciseLabel,
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l10n.searchExercisesHint,
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
              ),
              if (recent.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                _SectionTitle(l10n.recentExercises),
                ListCard(
                  children: [
                    for (final r in recent)
                      ListTile(
                        title: Text(r.name),
                        subtitle: Text(_lastTime(l10n, r)),
                        trailing: const Icon(Icons.add),
                        onTap: () => _pick(namesById[r.exerciseNameId]!),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              _SectionTitle(l10n.allExercises),
              if (all.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text(
                    l10n.noExercisesFound,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                ListCard(
                  children: [
                    for (final e in all)
                      ListTile(
                        title: Text(e.name),
                        trailing: const Icon(Icons.add),
                        onTap: () => _pick(e),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: OutlinedButton(
            onPressed: _create,
            child: Text(l10n.createExercise),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
