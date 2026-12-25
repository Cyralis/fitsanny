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
}

/// Fixed at the bottom of the log screen: the steppers of the selected set and
/// a 56 dp button. When [set] is null every set is logged and the button saves.
class LoggerDock extends StatelessWidget {
  const LoggerDock({
    super.key,
    required this.logged,
    required this.total,
    required this.set,
    required this.onSave,
  });

  final int logged;
  final int total;
  final LoggerDockSet? set;
  final VoidCallback onSave;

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
                  12,
                  AppSpacing.md,
                  12,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    _Title(set: set, logged: logged, total: total),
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
            // The text says it; the line is for the eye.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: ExcludeSemantics(
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : logged / total,
                  minHeight: 3,
                  backgroundColor: colors.surfaceContainerHigh,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.set, required this.logged, required this.total});

  final LoggerDockSet? set;
  final int logged;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final set = this.set;
    final style = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w600,
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 32),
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
          if (set != null && set.logged)
            TextButton(
              onPressed: set.onUnlog,
              child: Text(l10n.markSetNotLogged),
            )
          else if (set != null)
            Text(
              l10n.setsLoggedProgress(logged, total),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}
