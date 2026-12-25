import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/components/empty_state.dart';
import 'package:fitsanny/components/list_card.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:fitsanny/l10n/app_localizations.dart';

class TrainingsView extends StatelessWidget {
  const TrainingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return BlocBuilder<TrainingCubit, TrainingState>(
      builder: (context, state) {
        if (state is! TrainingsLoaded) {
          return const Center(child: CircularProgressIndicator());
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.trainingTooltip, style: theme.textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: state.trainings.isEmpty
                  ? EmptyState(
                      icon: Icons.fitness_center_outlined,
                      title: l10n.noTrainingsTitle,
                      message: l10n.noTrainingsAvailable,
                    )
                  : SingleChildScrollView(
                      child: ListCard(
                        children: [
                          for (final training in state.trainings)
                            Dismissible(
                              key: Key(training.id.toString()),
                              direction: DismissDirection.endToStart,
                              confirmDismiss: (_) => _confirmDeleteTraining(
                                context,
                                l10n,
                                training.title,
                              ),
                              onDismissed: (_) {
                                HapticFeedback.mediumImpact();
                                final messenger = ScaffoldMessenger.of(context);
                                final l10n = AppLocalizations.of(context)!;
                                context.read<TrainingCubit>().removeTraining(
                                  training.id!,
                                  onBackedUp: (backedUp) {
                                    if (!backedUp) {
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            l10n.deletedBackupFailed,
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                );
                              },
                              background: Container(
                                color: theme.colorScheme.errorContainer,
                                padding: const EdgeInsets.only(
                                  right: AppSpacing.md,
                                ),
                                alignment: Alignment.centerRight,
                                child: Icon(
                                  Icons.delete_outline,
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.only(
                                  left: AppSpacing.md,
                                  right: AppSpacing.xs,
                                ),
                                title: Text(training.title),
                                subtitle: Text(
                                  l10n.exercisesCount(
                                    training.exercises.length,
                                  ),
                                ),
                                trailing: IconButton(
                                  tooltip: l10n.edit,
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    context.go(
                                      '/training/update',
                                      extra: training,
                                    );
                                  },
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildNewTrainingButton(context, l10n),
          ],
        );
      },
    );
  }

  Future<bool> _confirmDeleteTraining(
    BuildContext context,
    AppLocalizations l10n,
    String title,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteTrainingTitle),
        content: Text(l10n.deleteTrainingMessage(title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Widget _buildNewTrainingButton(BuildContext context, AppLocalizations l10n) {
    return FilledButton.icon(
      icon: const Icon(Icons.add),
      label: Text(l10n.addTraining),
      onPressed: () {
        HapticFeedback.selectionClick();
        context.read<TrainingCubit>().startNewTraining(
          Training(title: '', description: '', exercises: []),
        );
        context.go('/training/new');
      },
    );
  }
}
