import 'package:fitsanny/components/empty_state.dart';
import 'package:fitsanny/components/list_card.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/since_last_time.dart';
import 'package:fitsanny/pages/home/charts/goal_progress_chart.dart';
import 'package:fitsanny/pages/home/home_cubit.dart';
import 'package:fitsanny/pages/home/home_state.dart';
import 'package:fitsanny/pages/logger/logger_cubit.dart';
import 'package:fitsanny/theme.dart';
import 'package:fitsanny/utils/format_delta.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [HomeProvider.provider],
      child: const HomeView(),
    );
  }
}

/// Today and the goals: the training to do next, the change since the last
/// log, and the top goals.
class HomeView extends StatelessWidget {
  /// [now] fixes the time used for the greeting; it is the current time when
  /// null.
  const HomeView({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.homeGreeting(homeTimeOfDay(l10n, (now ?? DateTime.now()).hour)),
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.homeSubtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: BlocBuilder<HomeCubit, HomeState>(
            builder: (context, state) {
              if (state is HomeLoaded) return _HomeContent(state: state);
              if (state is HomeError) {
                return Center(child: Text(l10n.errorPrefix(state.message)));
              }
              return const Center(child: CircularProgressIndicator());
            },
          ),
        ),
      ],
    );
  }
}

/// The word that completes "Good ... , Sanny" at [hour] (0 to 23).
String homeTimeOfDay(AppLocalizations l10n, int hour) {
  if (hour >= 6 && hour < 12) return l10n.homeTimeOfDayMorning;
  if (hour >= 12 && hour < 18) return l10n.homeTimeOfDayAfternoon;
  return l10n.homeTimeOfDayEvening;
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.state});

  final HomeLoaded state;

  @override
  Widget build(BuildContext context) {
    final sinceLast = state.sinceLast;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          if (state.upNext == null)
            const _NoTrainings()
          else
            _UpNextCard(upNext: state.upNext!),
          if (sinceLast != null) _SinceLastTime(data: sinceLast),
          _GoalsStrip(state: state),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 24),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

class _NoTrainings extends StatelessWidget {
  const _NoTrainings();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return EmptyState(
      icon: Icons.fitness_center_outlined,
      title: l10n.noTrainingsTitle,
      message: l10n.noTrainingsAvailable,
      action: FilledButton.icon(
        icon: const Icon(Icons.add),
        label: Text(l10n.addTraining),
        onPressed: () {
          HapticFeedback.selectionClick();
          context.go('/training/new');
        },
      ),
    );
  }
}

class _UpNextCard extends StatelessWidget {
  const _UpNextCard({required this.upNext});

  final UpNext upNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final training = upNext.training;
    final date = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    final meta = [
      l10n.exercisesCount(training.exercises.length),
      upNext.lastDone == null
          ? l10n.homeNotDoneYet
          : l10n.homeLastDone(date.format(upNext.lastDone!)),
    ].join(' · ');
    final names = [
      for (final exercise in training.exercises)
        if (exercise.exerciseName != null) exercise.exerciseName!,
    ];
    final preview = names.isEmpty
        ? null
        : names.length > 3
        ? l10n.homeExercisePreview(
            names.take(3).join(', '),
            training.exercises.length - 3,
          )
        : names.join(', ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _Badge(l10n.homeUpNext),
            ),
            Text(
              training.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(meta, style: muted),
            if (preview != null) Text(preview, style: muted),
            FilledButton(
              onPressed: () {
                HapticFeedback.mediumImpact();
                context.read<LoggerCubit>().chooseTraining(training);
                context.push('/log/new');
              },
              child: Text(l10n.startLogTooltip),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  context.go('/log');
                },
                child: Text(l10n.homeChooseAnotherTraining),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

class _SinceLastTime extends StatelessWidget {
  const _SinceLastTime({required this.data});

  final SinceLastTime data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final date = data.date == null
        ? null
        : DateFormat.yMMMd(locale).format(data.date!);
    final delta = data.volumeDelta;
    final heaviestDelta = data.heaviestDelta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        _SectionTitle(l10n.homeSinceLastTime),
        ListCard(
          children: [
            _DeltaRow(
              value: l10n.weightValue(data.volume),
              label: l10n.homeVolumeLabel(
                data.trainingName ?? l10n.unknownTraining,
                date ?? '',
              ),
              delta: delta,
              locale: locale,
            ),
            if (data.heaviestExerciseName != null)
              _DeltaRow(
                value: l10n.goalSubtitle(data.heaviestKgs, data.heaviestReps),
                label: l10n.homeHeaviestSetLabel(data.heaviestExerciseName!),
                delta: heaviestDelta,
                locale: locale,
              ),
          ],
        ),
      ],
    );
  }
}

/// A value with what it is, and its change against last time on the right.
class _DeltaRow extends StatelessWidget {
  const _DeltaRow({
    required this.value,
    required this.label,
    required this.delta,
    required this.locale,
  });

  final String value;
  final String label;
  final double? delta;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final change = delta;
    final isUp = change != null && !isNoChange(change) && change > 0;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 10,
        ),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: theme.textTheme.titleMedium),
                  Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (change != null)
              Flexible(
                flex: 2,
                child: Text(
                  isNoChange(change)
                      ? l10n.homeDeltaSameAsLastTime
                      : l10n.homeDeltaVsLastTime(formatDelta(change, locale)),
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: isUp ? FontWeight.w500 : FontWeight.w400,
                    color: isUp
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GoalsStrip extends StatelessWidget {
  const _GoalsStrip({required this.state});

  final HomeLoaded state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        _SectionTitle(
          l10n.homeGoalsTitle,
          action: TextButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              context.go('/goals');
            },
            child: Text(l10n.homeSeeAll),
          ),
        ),
        if (state.goals.isEmpty)
          EmptyState(
            icon: Icons.flag_outlined,
            title: l10n.noGoalsSetYet,
            message: l10n.noGoalsHint,
            // Outlined: the one filled button on Home is the main action above.
            action: OutlinedButton.icon(
              icon: const Icon(Icons.add),
              label: Text(l10n.addGoalTitle),
              onPressed: () {
                HapticFeedback.selectionClick();
                context.go('/goals');
              },
            ),
          )
        else
          ListCard(
            children: [
              for (final data in state.goals)
                GoalProgressChart(
                  data: data,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.go('/goals');
                  },
                ),
            ],
          ),
      ],
    );
  }
}
