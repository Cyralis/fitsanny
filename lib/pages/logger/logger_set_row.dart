import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// One set of the log, read only: the docked editor changes its values.
/// Tapping the row selects it for the dock.
class LoggerSetRow extends StatefulWidget {
  final int idx;
  final int reps;
  final double kgs;

  /// A logged set shows a check in place of its number.
  final bool logged;

  /// The set the dock opens on when nothing is selected.
  final bool next;

  /// The set the dock edits now.
  final bool selected;

  /// Counts the times the carry changed this row; each increase flashes the
  /// row once.
  final int carryPulse;
  final VoidCallback? onTap;

  const LoggerSetRow({
    super.key,
    required this.idx,
    required this.reps,
    required this.kgs,
    this.logged = false,
    this.next = false,
    this.selected = false,
    this.carryPulse = 0,
    this.onTap,
  });

  @override
  State<LoggerSetRow> createState() => _LoggerSetRowState();
}

class _LoggerSetRowState extends State<LoggerSetRow>
    with SingleTickerProviderStateMixin {
  /// 0 right after the carry changed the row, 1 at rest.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );

  /// The chip was filled a moment ago: play the set-logged beat.
  bool _justLogged = false;

  @override
  void didUpdateWidget(LoggerSetRow old) {
    super.didUpdateWidget(old);
    _justLogged = widget.logged && !old.logged;
    // Colour only, so it also runs when animations are reduced.
    if (widget.carryPulse != old.carryPulse) _pulse.forward(from: 0);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final Widget number;
    if (widget.logged) {
      number = _LoggedChip(
        // A chip that is not new does not play the beat again.
        animate: _justLogged,
        reduced: reduced,
        label: l10n.setLoggedLabel(widget.idx + 1),
      );
    } else if (widget.next) {
      number = Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.primary,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Text(
          '${widget.idx + 1}',
          style: theme.textTheme.labelLarge?.copyWith(
            color: colors.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    } else {
      number = Text('${widget.idx + 1}');
    }
    final radius = BorderRadius.circular(AppRadius.md);
    return Semantics(
      selected: widget.selected,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          final t = Curves.easeOut.transform(_pulse.value);
          return DecoratedBox(
            decoration: BoxDecoration(
              color: colors.primaryContainer.withValues(alpha: 1 - t),
              borderRadius: radius,
            ),
            child: child,
          );
        },
        // The tint and the outline cross-fade from one row to the next.
        child: AnimatedContainer(
          duration: Duration(milliseconds: reduced ? 100 : 160),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: widget.next ? colors.primaryContainer : Colors.transparent,
            borderRadius: radius,
            // The outline, not the tint alone, says which set is selected.
            border: Border.all(
              color: widget.selected ? colors.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onTap?.call();
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    spacing: AppSpacing.sm,
                    children: [
                      SizedBox(width: 34, child: Center(child: number)),
                      Expanded(
                        child: AnimatedBuilder(
                          animation: _pulse,
                          builder: (context, _) => Text(
                            l10n.goalSubtitle(widget.kgs, widget.reps),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Color.lerp(
                                colors.primary,
                                colors.onSurface,
                                Curves.easeOut.transform(_pulse.value),
                              ),
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The check of a logged set. When the set was just logged the chip goes from
/// filled to quiet in 120 ms and the check grows from 0.6 to 1; with reduced
/// motion the check only fades, in 100 ms.
class _LoggedChip extends StatefulWidget {
  const _LoggedChip({
    required this.animate,
    required this.reduced,
    required this.label,
  });

  final bool animate;
  final bool reduced;
  final String label;

  @override
  State<_LoggedChip> createState() => _LoggedChipState();
}

class _LoggedChipState extends State<_LoggedChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.reduced ? 100 : 120),
    value: widget.animate ? 0 : 1,
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeOut.transform(_controller.value);
        return Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Color.lerp(
              colors.primary,
              colors.surfaceContainerLow,
              widget.reduced ? 1 : t,
            ),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Opacity(
            opacity: t,
            child: Transform.scale(
              scale: widget.reduced ? 1 : 0.6 + 0.4 * t,
              child: child,
            ),
          ),
        );
      },
      child: Icon(
        Icons.check,
        size: 18,
        color: colors.primary,
        semanticLabel: widget.label,
      ),
    );
  }
}
