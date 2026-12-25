import 'dart:ui' show SemanticsRole;

import 'package:fitsanny/components/form_stepper.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';

/// The set the dock edits.
class LoggerDockSet {
  const LoggerDockSet({
    required this.fieldKey,
    required this.exerciseName,
    required this.number,
    required this.countInExercise,
    required this.kgs,
    required this.reps,
    required this.logged,
    required this.onKgsChanged,
    required this.onRepsChanged,
    required this.onLog,
    required this.onUnlog,
    this.onRemove,
    this.invalid = false,
  });

  /// Names the form fields and tells one set's steppers from another's.
  final String fieldKey;
  final String exerciseName;

  /// Position of the set in its exercise, from 1.
  final int number;
  final int countInExercise;
  final double kgs;
  final int reps;
  final bool logged;
  final ValueChanged<num?> onKgsChanged;
  final ValueChanged<num?> onRepsChanged;
  final VoidCallback onLog;
  final VoidCallback onUnlog;

  /// Takes this set out of the log. Null where it may not: a logged set, or
  /// the only set of its exercise.
  final VoidCallback? onRemove;

  /// A value is missing or below its minimum; the title row says so.
  final bool invalid;
}

/// Fixed at the bottom of the log screen: the steppers of the selected set and
/// a 56 dp button. When [set] is null every set is logged and the button saves.
class LoggerDock extends StatelessWidget {
  const LoggerDock({
    super.key,
    required this.logged,
    required this.total,
    required this.segments,
    required this.set,
    required this.onSave,
    this.caption,
    this.announcement,
  });

  final int logged;
  final int total;

  /// Whether each set is logged, exercise by exercise: one progress segment
  /// per set.
  final List<List<bool>> segments;
  final LoggerDockSet? set;
  final VoidCallback onSave;

  /// What the carry just changed, in the title row for a few seconds.
  final String? caption;

  /// What a screen reader says after a set is logged (a live region).
  final String? announcement;

  /// 24 / 700; the stepper scales it down when a value does not fit.
  static TextStyle _numerals(ThemeData theme) =>
      theme.textTheme.titleLarge!.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final set = this.set;
    return Material(
      color: colors.surface,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: Stack(
          children: [
            SafeArea(
              top: false,
              child: Padding(
                // 12 dp below plus the safe-area inset: the bottom bar is
                // not on this screen.
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  4,
                  AppSpacing.md,
                  12,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    _Title(
                      set: set,
                      logged: logged,
                      total: total,
                      caption: caption,
                    ),
                    if (set != null)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpacing.sm,
                        children: [
                          Expanded(
                            child: FormStepper(
                              key: ValueKey('kgs_${set.fieldKey}'),
                              name: 'kgs_${set.fieldKey}',
                              label: l10n.kgsLabel,
                              initialValue: set.kgs,
                              numeralStyle: _numerals(theme),
                              inlineError: false,
                              onUserChanged: set.onKgsChanged,
                            ),
                          ),
                          Expanded(
                            child: FormStepper(
                              key: ValueKey('reps_${set.fieldKey}'),
                              name: 'reps_${set.fieldKey}',
                              label: l10n.repsLabel,
                              initialValue: set.reps,
                              isInteger: true,
                              numeralStyle: _numerals(theme),
                              inlineError: false,
                              onUserChanged: set.onRepsChanged,
                            ),
                          ),
                        ],
                      ),
                    SizedBox(
                      height: 56,
                      child: set == null
                          // Not dimmed: a lockout is invisible, only ignored.
                          ? FilledButton.icon(
                              onPressed: onSave,
                              icon: const Icon(Icons.check, size: 22),
                              label: Text(l10n.saveLog),
                            )
                          : FilledButton(
                              onPressed: set.onLog,
                              child: Text(
                                set.logged
                                    ? l10n.updateSetN(set.number)
                                    : l10n.logSetN(set.number),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            // One segment per set; the text says it too, for screen readers.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Semantics(
                role: SemanticsRole.progressBar,
                label: l10n.setsLoggedProgress(logged, total),
                value: '$logged',
                minValue: '0',
                maxValue: '$total',
                child: ExcludeSemantics(
                  child: _SegmentedProgress(segments: segments),
                ),
              ),
            ),
            // Spoken in place of the caption and the numbers that change.
            if (announcement != null)
              Positioned(
                left: 0,
                top: 0,
                child: Semantics(
                  liveRegion: true,
                  label: announcement,
                  child: const SizedBox.square(dimension: 1),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A line of segments, one per set: 2 dp apart inside an exercise, 8 dp
/// between exercises. A segment that has just been filled grows from the left.
class _SegmentedProgress extends StatelessWidget {
  const _SegmentedProgress({required this.segments});

  final List<List<bool>> segments;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 4,
      child: Row(
        spacing: 8,
        children: [
          for (final exercise in segments)
            Expanded(
              flex: exercise.length,
              child: Row(
                spacing: 2,
                children: [
                  for (final filled in exercise)
                    Expanded(child: _Segment(filled: filled)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatefulWidget {
  const _Segment({required this.filled});

  final bool filled;

  @override
  State<_Segment> createState() => _SegmentState();
}

class _SegmentState extends State<_Segment>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: widget.filled ? 1 : 0,
  );

  @override
  void didUpdateWidget(_Segment old) {
    super.didUpdateWidget(old);
    if (widget.filled == old.filled) return;
    if (widget.filled) {
      _controller.duration = Duration(
        milliseconds: MediaQuery.disableAnimationsOf(context) ? 100 : 200,
      );
      _controller.forward(from: 0);
    } else {
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return ColoredBox(
      color: colors.surfaceContainerHigh,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = Curves.easeOut.transform(_controller.value);
          // Reduced motion: no growing, only a fade-in.
          return reduced
              ? Opacity(opacity: t, child: child)
              : Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: t,
                    heightFactor: 1,
                    child: child,
                  ),
                );
        },
        child: ColoredBox(color: colors.primary),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({
    required this.set,
    required this.logged,
    required this.total,
    required this.caption,
  });

  final LoggerDockSet? set;
  final int logged;
  final int total;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final set = this.set;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final style = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w600,
    );
    return ConstrainedBox(
      // 48 dp, so the action in the right slot has its full touch target and
      // the dock keeps its height whatever the slot shows.
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: AppSpacing.sm,
        children: [
          Flexible(
            child: Text(
              set == null
                  ? l10n.allSetsLogged(total)
                  : l10n.dockSetTitle(
                      set.exerciseName,
                      set.number,
                      set.countInExercise,
                    ),
              style: style,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // One slot, 48 dp tall. Priority: the error pill, then the caption of
          // the carry (a few seconds), then the action. It fades in over
          // 120 ms and out over 150 ms.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width / 2,
            ),
            child: AnimatedSwitcher(
              duration: Duration(milliseconds: reduced ? 100 : 120),
              reverseDuration: Duration(milliseconds: reduced ? 100 : 150),
              child: set != null && set.invalid
                  ? Semantics(
                      key: const ValueKey('pill'),
                      liveRegion: true,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          child: Text(
                            l10n.invalidNumber,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    )
                  : caption != null && set != null
                  // The live announcement says it; do not read it twice.
                  ? ExcludeSemantics(
                      key: ValueKey(caption),
                      child: Text(
                        caption!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    )
                  : set != null && set.logged
                  ? TextButton(
                      key: const ValueKey('unlog'),
                      style: _actionStyle(),
                      onPressed: set.onUnlog,
                      child: Text(l10n.markSetNotLogged),
                    )
                  : set?.onRemove != null
                  ? TextButton(
                      key: const ValueKey('remove'),
                      style: _actionStyle(color: theme.colorScheme.error),
                      onPressed: set!.onRemove,
                      child: Text(l10n.removeSetN(set.number)),
                    )
                  : const SizedBox.shrink(key: ValueKey('none')),
            ),
          ),
        ],
      ),
    );
  }

  /// 48 dp tall and at least 64 wide: the title row is as tall.
  static ButtonStyle _actionStyle({Color? color}) => TextButton.styleFrom(
    minimumSize: const Size(64, 48),
    foregroundColor: color,
  );
}
