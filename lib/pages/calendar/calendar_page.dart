import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/performance.dart';
import 'package:fitsanny/pages/calendar/calendar_cubit.dart';
import 'package:fitsanny/repositories/exercise_name_repository.dart';
import 'package:fitsanny/repositories/log_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class CalendarPage extends StatelessWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final database = context.read<DatabaseCubit>().database!;
        return CalendarCubit(
          logRepository: LogRepository(database),
          exerciseNameRepository: ExerciseNameRepository(database),
        );
      },
      child: const _CalendarView(),
    );
  }
}

class _CalendarView extends StatefulWidget {
  const _CalendarView();

  @override
  State<_CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<_CalendarView> {
  @override
  void initState() {
    super.initState();
    context.read<CalendarCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.calendarTitle)),
      body: BlocBuilder<CalendarCubit, CalendarState>(
        builder: (context, state) {
          if (state is CalendarLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is CalendarError) {
            return Center(child: Text(l10n.errorPrefix(state.message)));
          }
          if (state is! CalendarLoaded) return const SizedBox.shrink();

          final monthWorkouts = state.dailySummaries.fold<int>(
            0,
            (sum, day) => sum + day.workoutCount,
          );
          final monthVolume = state.dailySummaries.fold<double>(
            0,
            (sum, day) => sum + day.volume,
          );
          final selectedName = state.exerciseNames
              .where((exercise) => exercise.id == state.selectedExerciseNameId)
              .firstOrNull;
          final selectedDaySummary = state.dailySummaries
              .where(
                (summary) =>
                    DateUtils.isSameDay(summary.date, state.selectedDay),
              )
              .firstOrNull;
          final daysInMonth = DateUtils.getDaysInMonth(
            state.month.year,
            state.month.month,
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _MonthHeader(month: state.month),
              const SizedBox(height: 12),
              _MonthCalendar(
                month: state.month,
                selectedDay: state.selectedDay,
                summaries: state.dailySummaries,
              ),
              const SizedBox(height: 16),
              Text(l10n.monthlyWorkouts(monthWorkouts)),
              if (monthWorkouts == 0) Text(l10n.noWorkoutsThisMonth),
              const SizedBox(height: 4),
              Text(l10n.totalVolume(monthVolume)),
              const SizedBox(height: 8),
              Text(
                l10n.volumeChartTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Semantics(
                label: l10n.totalVolume(monthVolume),
                child: LayoutBuilder(
                  builder: (context, constraints) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) {
                      if (constraints.maxWidth <= 0) return;
                      final dayNumber =
                          (details.localPosition.dx /
                                  constraints.maxWidth *
                                  daysInMonth)
                              .floor() +
                          1;
                      context.read<CalendarCubit>().selectDay(
                        DateTime(
                          state.month.year,
                          state.month.month,
                          dayNumber.clamp(1, daysInMonth),
                        ),
                      );
                    },
                    child: SizedBox(
                      height: 150,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _DailyVolumePainter(
                          values: List<double>.generate(daysInMonth, (index) {
                            for (final summary in state.dailySummaries) {
                              if (summary.date.day == index + 1) {
                                return summary.volume;
                              }
                            }
                            return 0;
                          }),
                          color: Theme.of(context).colorScheme.primary,
                          gridColor: Theme.of(context).dividerColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (state.dailySummaries.isNotEmpty)
                ExpansionTile(
                  title: Text(l10n.dailyDetails),
                  tilePadding: EdgeInsets.zero,
                  children: state.dailySummaries
                      .map(
                        (summary) => ListTile(
                          title: Text(
                            DateFormat.yMMMd(
                              Localizations.localeOf(context).toString(),
                            ).format(summary.date),
                          ),
                          subtitle: Text(
                            l10n.monthlyWorkouts(summary.workoutCount),
                          ),
                          trailing: Text(l10n.dailyVolume(summary.volume)),
                        ),
                      )
                      .toList(),
                ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: state.selectedExerciseNameId,
                decoration: InputDecoration(labelText: l10n.selectExercise),
                items: state.exerciseNames
                    .map(
                      (exercise) => DropdownMenuItem<int>(
                        value: exercise.id,
                        child: Text(exercise.name),
                      ),
                    )
                    .toList(),
                onChanged: context.read<CalendarCubit>().selectExercise,
              ),
              if (selectedName != null &&
                  state.allTimePerformance.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.startingWeight(state.allTimePerformance.first.topWeight),
                ),
                Text(
                  l10n.latestWeight(state.allTimePerformance.last.topWeight),
                ),
                Text(
                  l10n.weightChange(
                    state.allTimePerformance.last.topWeight -
                        state.allTimePerformance.first.topWeight,
                    state.allTimePerformance.first.topWeight == 0
                        ? 0
                        : ((state.allTimePerformance.last.topWeight -
                                      state
                                          .allTimePerformance
                                          .first
                                          .topWeight) /
                                  state.allTimePerformance.first.topWeight) *
                              100,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${selectedName.name} · ${DateFormat.yMMMM(Localizations.localeOf(context).toString()).format(state.month)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (state.monthPerformance.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(l10n.noExerciseSessionsThisMonth),
                  )
                else
                  Semantics(
                    label:
                        '${selectedName.name}: ${l10n.latestWeight(state.monthPerformance.last.topWeight)}',
                    child: LayoutBuilder(
                      builder: (context, constraints) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) {
                          if (constraints.maxWidth <= 0 ||
                              state.monthPerformance.isEmpty) {
                            return;
                          }
                          final targetDay =
                              (details.localPosition.dx /
                                      constraints.maxWidth *
                                      (daysInMonth - 1))
                                  .round() +
                              1;
                          final nearestPoint = state.monthPerformance.reduce(
                            (left, right) =>
                                (left.date.day - targetDay).abs() <=
                                    (right.date.day - targetDay).abs()
                                ? left
                                : right,
                          );
                          context.read<CalendarCubit>().selectDay(
                            nearestPoint.date,
                          );
                        },
                        child: SizedBox(
                          height: 140,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _WeightProgressPainter(
                              points: state.monthPerformance,
                              color: Theme.of(context).colorScheme.secondary,
                              gridColor: Theme.of(context).dividerColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (state.monthPerformance.isNotEmpty)
                  ExpansionTile(
                    title: Text(l10n.exerciseProgressDetails),
                    tilePadding: EdgeInsets.zero,
                    children: state.monthPerformance
                        .map(
                          (point) => ListTile(
                            title: Text(
                              DateFormat.yMMMd(
                                Localizations.localeOf(context).toString(),
                              ).format(point.date),
                            ),
                            subtitle: Text(l10n.totalVolume(point.volume)),
                            trailing: Text(l10n.latestWeight(point.topWeight)),
                          ),
                        )
                        .toList(),
                  ),
              ] else if (state.selectedExerciseNameId != null) ...[
                const SizedBox(height: 12),
                Text(l10n.noExerciseHistory),
              ],
              const Divider(height: 32),
              Text(
                DateFormat.yMMMMd(
                  Localizations.localeOf(context).toString(),
                ).format(state.selectedDay),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (selectedDaySummary != null)
                Text(l10n.dailyVolume(selectedDaySummary.volume)),
              if (state.selectedDayLogs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(l10n.noWorkoutsOnDay),
                )
              else
                ...state.selectedDayLogs.map(
                  (log) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(log.trainingName ?? l10n.unknownTraining),
                    subtitle: Text(l10n.setsCount(log.sets.length)),
                    trailing: log.createdAt == null
                        ? null
                        : Text(
                            DateFormat.Hm(
                              Localizations.localeOf(context).toString(),
                            ).format(log.createdAt!),
                          ),
                    onTap: () => context.go('/log/edit', extra: log),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.month});

  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<CalendarCubit>();
    final locale = Localizations.localeOf(context).toString();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: l10n.previousMonthTooltip,
          onPressed: () => cubit.changeMonth(-1),
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          DateFormat.yMMMM(locale).format(month),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        IconButton(
          tooltip: l10n.nextMonthTooltip,
          onPressed: () => cubit.changeMonth(1),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({
    required this.month,
    required this.selectedDay,
    required this.summaries,
  });

  final DateTime month;
  final DateTime selectedDay;
  final List<DailyWorkoutSummary> summaries;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final offset = DateUtils.firstDayOffset(
      month.year,
      month.month,
      localizations,
    );
    final dayCount = DateUtils.getDaysInMonth(month.year, month.month);
    final itemCount = ((offset + dayCount + 6) ~/ 7) * 7;
    final weekdays = List<String>.generate(
      7,
      (index) => localizations
          .narrowWeekdays[(localizations.firstDayOfWeekIndex + index) % 7],
    );
    final summariesByDay = {
      for (final summary in summaries) summary.date.day: summary,
    };
    final cubit = context.read<CalendarCubit>();
    final theme = Theme.of(context);

    return Column(
      children: [
        Row(
          children: weekdays
              .map(
                (weekday) => Expanded(
                  child: Center(
                    child: Text(weekday, style: theme.textTheme.labelSmall),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 4),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: itemCount,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: 1.25,
          ),
          itemBuilder: (context, index) {
            final dayNumber = index - offset + 1;
            if (dayNumber < 1 || dayNumber > dayCount) {
              return const SizedBox.shrink();
            }
            final day = DateTime(month.year, month.month, dayNumber);
            final selected = DateUtils.isSameDay(day, selectedDay);
            final hasWorkout = summariesByDay.containsKey(dayNumber);
            final colorScheme = theme.colorScheme;
            return InkWell(
              customBorder: const CircleBorder(),
              onTap: () => cubit.selectDay(day),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: selected ? colorScheme.primary : Colors.transparent,
                    shape: BoxShape.circle,
                    border: hasWorkout && !selected
                        ? Border.all(color: colorScheme.primary)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$dayNumber',
                        style: TextStyle(
                          color: selected ? colorScheme.onPrimary : null,
                        ),
                      ),
                      if (hasWorkout)
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: selected
                                ? colorScheme.onPrimary
                                : colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _DailyVolumePainter extends CustomPainter {
  const _DailyVolumePainter({
    required this.values,
    required this.color,
    required this.gridColor,
  });

  final List<double> values;
  final Color color;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.width <= 0 || size.height <= 0) return;
    const horizontalPadding = 8.0;
    const verticalPadding = 10.0;
    final chartWidth = size.width - horizontalPadding * 2;
    final chartHeight = size.height - verticalPadding * 2;
    final maxValue = values.reduce(
      (left, right) => left > right ? left : right,
    );
    if (maxValue <= 0) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.5;
    for (var line = 0; line <= 2; line++) {
      final y = verticalPadding + chartHeight * line / 2;
      canvas.drawLine(
        Offset(horizontalPadding, y),
        Offset(size.width - horizontalPadding, y),
        gridPaint,
      );
    }

    final barPaint = Paint()..color = color;
    final slotWidth = chartWidth / values.length;
    final barWidth = math.max(1.5, slotWidth * 0.62).toDouble();
    for (var index = 0; index < values.length; index++) {
      final value = values[index];
      if (value <= 0) continue;
      final barHeight = chartHeight * value / maxValue;
      final left =
          horizontalPadding + index * slotWidth + (slotWidth - barWidth) / 2;
      final top = verticalPadding + chartHeight - barHeight;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, barWidth, barHeight),
          const Radius.circular(2),
        ),
        barPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DailyVolumePainter oldDelegate) =>
      !listEquals(oldDelegate.values, values) ||
      oldDelegate.color != color ||
      oldDelegate.gridColor != gridColor;
}

class _WeightProgressPainter extends CustomPainter {
  const _WeightProgressPainter({
    required this.points,
    required this.color,
    required this.gridColor,
  });

  final List<ExercisePerformancePoint> points;
  final Color color;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.width <= 0 || size.height <= 0) return;
    const padding = 12.0;
    final chartWidth = size.width - padding * 2;
    final chartHeight = size.height - padding * 2;
    final weights = points.map((point) => point.topWeight).toList();
    final minWeight = weights.reduce(
      (left, right) => left < right ? left : right,
    );
    final maxWeight = weights.reduce(
      (left, right) => left > right ? left : right,
    );
    final weightRange = maxWeight - minWeight;
    final monthStart = DateTime(
      points.first.date.year,
      points.first.date.month,
    );
    final monthEnd = DateTime(
      points.first.date.year,
      points.first.date.month + 1,
    );
    final daySpan = math.max(1, monthEnd.difference(monthStart).inDays - 1);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.5;
    for (var line = 0; line <= 2; line++) {
      final y = padding + chartHeight * line / 2;
      canvas.drawLine(
        Offset(padding, y),
        Offset(size.width - padding, y),
        gridPaint,
      );
    }

    final chartPoints = <Offset>[];
    for (final point in points) {
      final dayOffset = point.date.difference(monthStart).inDays;
      final x = padding + chartWidth * dayOffset / daySpan;
      final yFraction = weightRange == 0
          ? 0.5
          : (maxWeight - point.topWeight) / weightRange;
      final y = padding + chartHeight * yFraction;
      chartPoints.add(Offset(x, y));
    }

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path()..moveTo(chartPoints.first.dx, chartPoints.first.dy);
    for (final point in chartPoints.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path, linePaint);
    final pointPaint = Paint()..color = color;
    for (final point in chartPoints) {
      canvas.drawCircle(point, 3.5, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WeightProgressPainter oldDelegate) =>
      !listEquals(oldDelegate.points, points) ||
      oldDelegate.color != color ||
      oldDelegate.gridColor != gridColor;
}
