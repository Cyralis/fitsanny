import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/components/app_dropdown.dart';
import 'package:fitsanny/components/labeled_field.dart';
import 'package:fitsanny/components/list_card.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/performance.dart';
import 'package:fitsanny/pages/calendar/calendar_cubit.dart';
import 'package:fitsanny/repositories/exercise_name_repository.dart';
import 'package:fitsanny/repositories/log_repository.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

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

          final locale = Localizations.localeOf(context).toString();
          final theme = Theme.of(context);
          final monthAndUnit =
              '${DateFormat.MMMM(locale).format(state.month)} · kg';
          final titleStyle = theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          );

          return ListView(
            children: [
              Text(l10n.calendarTitle, style: theme.textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _MonthHeader(month: state.month),
                      const SizedBox(height: 12),
                      _MonthCalendar(
                        month: state.month,
                        selectedDay: state.selectedDay,
                        summaries: state.dailySummaries,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(l10n.monthlyWorkouts(monthWorkouts)),
              if (monthWorkouts == 0) Text(l10n.noWorkoutsThisMonth),
              const SizedBox(height: 4),
              Text(l10n.totalVolume(monthVolume)),
              if (monthVolume > 0) ...[
                const SizedBox(height: AppSpacing.md),
                _ChartCard(
                  title: l10n.volumeChartTitle,
                  detail: monthAndUnit,
                  semanticLabel: l10n.totalVolume(monthVolume),
                  daysInMonth: daysInMonth,
                  onDayTap: (day) => context.read<CalendarCubit>().selectDay(
                    DateTime(state.month.year, state.month.month, day),
                  ),
                  painter: _DailyVolumePainter(
                    values: List<double>.generate(daysInMonth, (index) {
                      for (final summary in state.dailySummaries) {
                        if (summary.date.day == index + 1) {
                          return summary.volume;
                        }
                      }
                      return 0;
                    }),
                    color: theme.colorScheme.primary,
                    axis: _Axis.of(context, daysInMonth),
                  ),
                ),
              ],
              if (state.dailySummaries.isNotEmpty)
                ExpansionTile(
                  title: Text(l10n.dailyDetails),
                  tilePadding: EdgeInsets.zero,
                  shape: const Border(),
                  children: state.dailySummaries
                      .map(
                        (summary) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            DateFormat.yMMMd(locale).format(summary.date),
                          ),
                          subtitle: Text(
                            l10n.workoutsCount(summary.workoutCount),
                          ),
                          trailing: Text(l10n.weightValue(summary.volume)),
                        ),
                      )
                      .toList(),
                ),
              const SizedBox(height: 16),
              LabeledField(
                label: l10n.exerciseLabel,
                child: AppDropdown<int>(
                  value: state.selectedExerciseNameId,
                  hintText: l10n.selectExercise,
                  items: {
                    for (final exercise in state.exerciseNames)
                      exercise.id: exercise.name,
                  },
                  onChanged: context.read<CalendarCubit>().selectExercise,
                ),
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
                if (state.monthPerformance.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(l10n.noExerciseSessionsThisMonth),
                  )
                else
                  _ChartCard(
                    title: selectedName.name,
                    detail: monthAndUnit,
                    semanticLabel:
                        '${selectedName.name}: ${l10n.latestWeight(state.monthPerformance.last.topWeight)}',
                    daysInMonth: daysInMonth,
                    onDayTap: (day) {
                      final nearestPoint = state.monthPerformance.reduce(
                        (left, right) =>
                            (left.date.day - day).abs() <=
                                (right.date.day - day).abs()
                            ? left
                            : right,
                      );
                      context.read<CalendarCubit>().selectDay(
                        nearestPoint.date,
                      );
                    },
                    painter: _WeightProgressPainter(
                      points: state.monthPerformance,
                      latestLabel: l10n.weightValue(
                        state.monthPerformance.last.topWeight,
                      ),
                      color: theme.colorScheme.secondary,
                      axis: _Axis.of(context, daysInMonth),
                    ),
                  ),
                if (state.monthPerformance.isNotEmpty)
                  ExpansionTile(
                    title: Text(l10n.exerciseProgressDetails),
                    tilePadding: EdgeInsets.zero,
                    shape: const Border(),
                    children: state.monthPerformance
                        .map(
                          (point) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              DateFormat.yMMMd(locale).format(point.date),
                            ),
                            subtitle: Text(l10n.totalVolume(point.volume)),
                            trailing: Text(l10n.weightValue(point.topWeight)),
                          ),
                        )
                        .toList(),
                  ),
              ] else if (state.selectedExerciseNameId != null) ...[
                const SizedBox(height: 12),
                Text(l10n.noExerciseHistory),
              ],
              const SizedBox(height: AppSpacing.lg),
              Text(
                DateFormat.yMMMMd(locale).format(state.selectedDay),
                style: titleStyle,
              ),
              if (selectedDaySummary != null)
                Text(l10n.dailyVolume(selectedDaySummary.volume)),
              if (state.selectedDayLogs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(l10n.noWorkoutsOnDay),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: ListCard(
                    children: [
                      for (final log in state.selectedDayLogs)
                        ListTile(
                          title: Text(log.trainingName ?? l10n.unknownTraining),
                          subtitle: Text(
                            [
                              if (log.createdAt != null)
                                DateFormat.Hm(locale).format(log.createdAt!),
                              l10n.setsCount(log.sets.length),
                            ].join(' · '),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go('/log/edit', extra: log),
                        ),
                    ],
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
          style: Theme.of(context).textTheme.titleMedium,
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
                    child: Text(
                      weekday,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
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
            mainAxisExtent: 44,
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
            return Center(
              child: Semantics(
                button: true,
                selected: selected,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: () => cubit.selectDay(day),
                  child: Ink(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: selected
                          ? colorScheme.primary
                          : hasWorkout
                          ? colorScheme.primaryContainer
                          : null,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNumber',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.2,
                            fontWeight: selected || hasWorkout
                                ? FontWeight.w500
                                : null,
                            color: selected
                                ? colorScheme.onPrimary
                                : hasWorkout
                                ? colorScheme.onPrimaryContainer
                                : null,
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
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.detail,
    required this.semanticLabel,
    required this.daysInMonth,
    required this.onDayTap,
    required this.painter,
  });

  final String title;
  final String detail;
  final String semanticLabel;
  final int daysInMonth;
  final ValueChanged<int> onDayTap;
  final CustomPainter painter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  detail,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            Semantics(
              label: semanticLabel,
              child: LayoutBuilder(
                builder: (context, constraints) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) => onDayTap(
                    chartDayAt(
                      details.localPosition.dx,
                      constraints.maxWidth,
                      daysInMonth,
                    ),
                  ),
                  child: CustomPaint(
                    size: const Size(double.infinity, 150),
                    painter: painter,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Room for the value labels, left of the plot.
const double _axisWidth = 44;

/// The day of the month under [dx] in a chart that is [width] wide.
@visibleForTesting
int chartDayAt(double dx, double width, int daysInMonth) =>
    ((dx - _axisWidth) / math.max(1, width - _axisWidth) * daysInMonth)
        .floor()
        .clamp(0, daysInMonth - 1) +
    1;

/// The smallest 1, 2, 2.5 or 5 × 10ⁿ whose double reaches [max].
@visibleForTesting
double volumeAxisStep(double max) {
  final half = max / 2;
  final power = math.pow(10, (math.log(half) / math.ln10).floor()).toDouble();
  return [1, 2, 2.5, 5]
          .map((factor) => factor * power)
          .where((step) => step >= half)
          .firstOrNull ??
      10 * power;
}

/// Grid values around [min]..[max] on multiples of 5 kg, at most five lines.
@visibleForTesting
List<double> weightAxis(double min, double max) {
  final low = (min / 5).floor() * 5.0;
  final range = math.max(5.0, (max / 5).ceil() * 5.0 - low);
  final step = (range / 20).ceil() * 5.0;
  return [for (var i = 0; i <= (range / step).ceil(); i++) low + i * step];
}

/// Grid lines and labels shared by both month charts.
class _Axis {
  const _Axis({
    required this.daysInMonth,
    required this.locale,
    required this.gridColor,
    required this.labelStyle,
  });

  factory _Axis.of(BuildContext context, int daysInMonth) {
    final theme = Theme.of(context);
    return _Axis(
      daysInMonth: daysInMonth,
      locale: Localizations.localeOf(context).toString(),
      gridColor: theme.colorScheme.outlineVariant,
      labelStyle: theme.textTheme.bodySmall!.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }

  final int daysInMonth;
  final String locale;
  final Color gridColor;
  final TextStyle labelStyle;

  static const double _top = 8;
  static const double _bottom = 24;

  /// Horizontal center of [day]'s slot.
  double x(int day, Size size) =>
      _axisWidth + (size.width - _axisWidth) * (day - 0.5) / daysInMonth;

  double y(double value, List<double> lines, Size size) {
    final fraction = (value - lines.first) / (lines.last - lines.first);
    return size.height - _bottom - (size.height - _top - _bottom) * fraction;
  }

  void paint(Canvas canvas, Size size, List<double> lines) {
    final paint = Paint()..color = gridColor;
    final format = NumberFormat.decimalPattern(locale);
    for (final value in lines) {
      final lineY = y(value, lines, size);
      canvas.drawLine(
        Offset(_axisWidth, lineY),
        Offset(size.width, lineY),
        paint,
      );
      final label = text(format.format(value), labelStyle);
      label.paint(
        canvas,
        Offset(_axisWidth - 8 - label.width, lineY - label.height / 2),
      );
    }
    for (var day = 1; day <= daysInMonth; day += 7) {
      final label = text('$day', labelStyle);
      label.paint(
        canvas,
        Offset(x(day, size) - label.width / 2, size.height - label.height),
      );
    }
  }

  static TextPainter text(String value, TextStyle style) => TextPainter(
    text: TextSpan(text: value, style: style),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  bool operator ==(Object other) =>
      other is _Axis &&
      other.daysInMonth == daysInMonth &&
      other.locale == locale &&
      other.gridColor == gridColor &&
      other.labelStyle == labelStyle;

  @override
  int get hashCode => Object.hash(daysInMonth, locale, gridColor, labelStyle);
}

class _DailyVolumePainter extends CustomPainter {
  const _DailyVolumePainter({
    required this.values,
    required this.color,
    required this.axis,
  });

  final List<double> values;
  final Color color;
  final _Axis axis;

  @override
  void paint(Canvas canvas, Size size) {
    final maxValue = values.fold<double>(0, math.max);
    if (maxValue <= 0) return;
    final step = volumeAxisStep(maxValue);
    final lines = [0.0, step, step * 2];
    axis.paint(canvas, size, lines);

    final paint = Paint()..color = color;
    for (final (index, value) in values.indexed) {
      if (value <= 0) continue;
      final center = axis.x(index + 1, size);
      canvas.drawRRect(
        RRect.fromLTRBR(
          center - 3,
          axis.y(value, lines, size),
          center + 3,
          axis.y(0, lines, size),
          const Radius.circular(1.5),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DailyVolumePainter oldDelegate) =>
      !listEquals(oldDelegate.values, values) ||
      oldDelegate.color != color ||
      oldDelegate.axis != axis;
}

class _WeightProgressPainter extends CustomPainter {
  const _WeightProgressPainter({
    required this.points,
    required this.latestLabel,
    required this.color,
    required this.axis,
  });

  final List<ExercisePerformancePoint> points;
  final String latestLabel;
  final Color color;
  final _Axis axis;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final weights = points.map((point) => point.topWeight);
    final lines = weightAxis(
      weights.reduce(math.min),
      weights.reduce(math.max),
    );
    axis.paint(canvas, size, lines);

    final offsets = [
      for (final point in points)
        Offset(
          axis.x(point.date.day, size),
          axis.y(point.topWeight, lines, size),
        ),
    ];
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(Path()..addPolygon(offsets, false), line);
    final hollow = Paint()..color = Colors.white;
    for (final offset in offsets.take(offsets.length - 1)) {
      canvas.drawCircle(offset, 3.5, hollow);
      canvas.drawCircle(offset, 3.5, line);
    }
    canvas.drawCircle(offsets.last, 4.5, Paint()..color = color);

    final label = _Axis.text(
      latestLabel,
      axis.labelStyle.copyWith(color: color, fontWeight: FontWeight.w600),
    );
    // Beside the point, or above it when the month is nearly over.
    final last = offsets.last;
    final fits = last.dx + 10 + label.width <= size.width;
    label.paint(
      canvas,
      fits
          ? Offset(last.dx + 10, last.dy - label.height / 2)
          : Offset(
              size.width - label.width,
              last.dy >= label.height + 8
                  ? last.dy - label.height - 8
                  : last.dy + 8,
            ),
    );
  }

  @override
  bool shouldRepaint(covariant _WeightProgressPainter oldDelegate) =>
      !listEquals(oldDelegate.points, points) ||
      oldDelegate.latestLabel != latestLabel ||
      oldDelegate.color != color ||
      oldDelegate.axis != axis;
}
