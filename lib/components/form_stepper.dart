import 'dart:async';

import 'package:fitsanny/components/labeled_field.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:intl/intl.dart';

class FormStepper extends StatefulWidget {
  final String name;
  final String label;
  final num initialValue;
  final bool isInteger;
  final num minValue;
  final bool showStepperButtons;

  /// Sentence shown under the field when its value is missing or below
  /// [minValue]. Defaults to the generic "Enter a valid number".
  final String? errorText;

  /// Turn off where a table head names the column; [label] is still spoken.
  final bool showLabel;

  /// Style of the value. Set: the value shrinks to fit instead of being cut.
  final TextStyle? numeralStyle;

  /// Where an invalid value says so. False: the field only turns red and the
  /// caller shows the sentence elsewhere, so the layout does not move.
  final bool inlineError;

  /// Called with the new value when the user types or taps +/-; null while
  /// the typed text is not a valid number. Not called when the field is set
  /// from outside (see [FormFieldState.didChange]).
  final ValueChanged<num?>? onUserChanged;

  const FormStepper({
    required this.name,
    required this.label,
    this.initialValue = 0,
    this.isInteger = false,
    this.minValue = 0,
    this.showStepperButtons = true,
    this.errorText,
    this.showLabel = true,
    this.numeralStyle,
    this.inlineError = true,
    this.onUserChanged,
    super.key,
  });

  @override
  State<FormStepper> createState() => _FormStepperState();
}

class _FormStepperState extends State<FormStepper> {
  late TextEditingController _controller;
  late num _currentValue;

  /// "," in it and de, "." in en. Typing either is read the same.
  String _decimalSep = '.';

  @override
  void initState() {
    super.initState();
    _currentValue = widget.initialValue;
    _controller = TextEditingController(text: _formatValue(_currentValue));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sep = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    ).symbols.DECIMAL_SEP;
    if (sep != _decimalSep) {
      _decimalSep = sep;
      _controller.text = _formatValue(_currentValue);
    }
  }

  String _formatValue(num value) {
    final text = widget.isInteger || value == value.truncate()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
    return text.replaceAll('.', _decimalSep);
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// The value one step from now, as [_step] will set it.
  num _stepped(int direction) {
    // One decimal is all a weight shows; keep sums such as 62.3 + 1 exact.
    final next = widget.isInteger
        ? _currentValue.toInt() + direction
        : ((_currentValue + direction) * 10).round() / 10;
    final clamped = next.clamp(widget.minValue, double.infinity);
    return widget.isInteger ? clamped.toInt() : clamped;
  }

  /// Steps by one; false when the value is already at its minimum.
  bool _step(int direction) {
    final before = _currentValue;
    setState(() {
      _currentValue = _stepped(direction);
      _controller.text = _formatValue(_currentValue);
    });
    return _currentValue != before;
  }

  /// One step, however the button was pressed.
  bool _stepAndNotify(int direction, FormFieldState<num> field) {
    final changed = _step(direction);
    field.didChange(_currentValue);
    widget.onUserChanged?.call(_currentValue);
    return changed;
  }

  // Hold to repeat: a Listener and a Timer, not onLongPress, which fires once
  // and late. A press steps at once; after [_holdDelay] it repeats, faster
  // after [_fastAfter]. Releasing, leaving the button or reaching the minimum
  // ends it.
  static const _holdDelay = Duration(milliseconds: 350);
  static const _fastAfter = Duration(milliseconds: 1200);
  static const _fastInterval = Duration(microseconds: 62500); // 16 a second

  /// 8 steps a second for a weight, 6 for reps, until [_fastAfter].
  Duration get _slowInterval => widget.isInteger
      ? const Duration(microseconds: 166667)
      : const Duration(milliseconds: 125);

  Timer? _holdTimer;
  Duration _heldFor = Duration.zero;
  int _holdSteps = 0;

  /// The press already stepped, so the tap that ends it must not. Keyboard
  /// and screen reader activations have no press and do step.
  bool _pressStepped = false;

  void _startHold(int direction, FormFieldState<num> field) {
    _holdTimer?.cancel();
    _pressStepped = true;
    _heldFor = Duration.zero;
    _holdSteps = 0;
    HapticFeedback.selectionClick();
    _stepAndNotify(direction, field);
    if (_stepped(direction) != _currentValue) {
      _scheduleRepeat(direction, field, _holdDelay);
    }
  }

  void _scheduleRepeat(
    int direction,
    FormFieldState<num> field,
    Duration after,
  ) {
    _heldFor += after;
    _holdTimer = Timer(after, () {
      if (!mounted) return;
      _stepAndNotify(direction, field);
      _holdSteps++;
      final fast = _heldFor >= _fastAfter;
      // A haptic for every step up to 8 a second, then for every third.
      if (!fast || _holdSteps % 3 == 0) HapticFeedback.selectionClick();
      // Stops at the minimum.
      if (_stepped(direction) != _currentValue) {
        _scheduleRepeat(direction, field, fast ? _fastInterval : _slowInterval);
      }
    });
  }

  void _endPress() {
    _holdTimer?.cancel();
    _holdTimer = null;
    // The tap of the same release runs in this event; clear the flag after.
    scheduleMicrotask(() => _pressStepped = false);
  }

  /// Shows a value that was set from outside, such as a carried-forward one.
  /// Values that came from this field already match [_currentValue].
  void _showExternalValue(num? value) {
    if (value == null || value == _currentValue) return;
    setState(() {
      _currentValue = value;
      _controller.text = _formatValue(value);
    });
  }

  /// A tap selects the whole value, so typing replaces it.
  void _selectAll() {
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  void _onChanged(String value, FormFieldState<num> field) {
    final val = widget.isInteger
        ? int.tryParse(value)
        : double.tryParse(value.replaceAll(',', '.'));
    final validValue = val != null && val >= widget.minValue ? val : null;
    if (validValue != null) _currentValue = validValue;
    field.didChange(validValue);
    widget.onUserChanged?.call(validValue);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FormBuilderField<num>(
      name: widget.name,
      initialValue: _currentValue,
      onChanged: _showExternalValue,
      validator: (val) => val == null || val < widget.minValue
          ? widget.errorText ?? l10n.invalidNumber
          : null,
      builder: (field) {
        final baseStyle =
            widget.numeralStyle ??
            Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            );
        Widget textField(TextStyle? style) => TextField(
          controller: _controller,
          onTap: _selectAll,
          textAlign: TextAlign.center,
          style: style,
          inputFormatters: [
            if (widget.isInteger)
              FilteringTextInputFormatter.digitsOnly
            else ...[
              // Italian and German number pads only have a comma; either
              // separator is typed, the locale's one is shown.
              FilteringTextInputFormatter.deny(
                RegExp(r'[.,]'),
                replacementString: _decimalSep,
              ),
              FilteringTextInputFormatter.allow(
                RegExp('^\\d*${RegExp.escape(_decimalSep)}?\\d{0,1}'),
              ),
            ],
          ],
          keyboardType: TextInputType.numberWithOptions(
            decimal: !widget.isInteger,
            signed: false,
          ),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            errorText: widget.inlineError ? field.errorText : null,
            // Without a line under the field the border says which one is
            // wrong, until the value is valid again.
            enabledBorder: !widget.inlineError && _refused(field)
                ? Theme.of(context).inputDecorationTheme.errorBorder
                : null,
            focusedBorder: !widget.inlineError && _refused(field)
                ? Theme.of(context).inputDecorationTheme.focusedErrorBorder
                : null,
            errorMaxLines: 2,
            prefixIconConstraints: const BoxConstraints(),
            suffixIconConstraints: const BoxConstraints(),
            prefixIcon: widget.showStepperButtons
                ? _buildButton(Icons.remove, l10n.decreaseTooltip, -1, field)
                : null,
            suffixIcon: widget.showStepperButtons
                ? _buildButton(Icons.add, l10n.increaseTooltip, 1, field)
                : null,
          ),
          onChanged: (val) => _onChanged(val, field),
          onEditingComplete: () {
            if (field.value != null) {
              _controller.text = _formatValue(field.value!);
            }
            FocusScope.of(context).unfocus();
          },
        );
        // The value scales down to the room it has, never up.
        final input = widget.numeralStyle == null
            ? textField(baseStyle)
            : LayoutBuilder(
                builder: (context, constraints) => ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) =>
                      textField(_fitted(baseStyle!, constraints.maxWidth)),
                ),
              );
        // Swiping up or down changes the value with no hold gesture.
        final adjustable = widget.showStepperButtons
            ? Semantics(
                value: _formatValue(_currentValue),
                increasedValue: _formatValue(_stepped(1)),
                decreasedValue: _formatValue(_stepped(-1)),
                onIncrease: () => _stepAndNotify(1, field),
                onDecrease: () => _stepAndNotify(-1, field),
                child: input,
              )
            : input;
        return widget.showLabel
            ? LabeledField(label: widget.label, child: adjustable)
            : Semantics(label: widget.label, child: adjustable);
      },
    );
  }

  /// The last check refused the value and it has not been changed since.
  bool _refused(FormFieldState<num> field) =>
      field.hasError && field.value == null;

  /// [style], smaller when the value is wider than the room between the two
  /// buttons.
  TextStyle _fitted(TextStyle style, double maxWidth) {
    final room = maxWidth - 2 * 40 - 8;
    final painter = TextPainter(
      text: TextSpan(text: _controller.text, style: style),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    if (width <= room || width == 0 || room <= 0) return style;
    return style.copyWith(fontSize: style.fontSize! * room / width);
  }

  Widget _buildButton(
    IconData icon,
    String tooltip,
    int direction,
    FormFieldState<num> field,
  ) {
    final line = BorderSide(
      color: Theme.of(context).colorScheme.outlineVariant,
    );
    const size = Size(40, 48);
    return Listener(
      onPointerDown: (_) => _startHold(direction, field),
      onPointerMove: (event) {
        // Leaving the button ends the hold.
        if (!(Offset.zero & size).contains(event.localPosition)) {
          _holdTimer?.cancel();
        }
      },
      onPointerUp: (_) => _endPress(),
      onPointerCancel: (_) => _endPress(),
      child: Container(
        width: size.width,
        height: size.height,
        decoration: BoxDecoration(
          border: icon == Icons.remove
              ? BorderDirectional(end: line)
              : BorderDirectional(start: line),
        ),
        // Pressing is a hold here, not a request for the tooltip.
        child: Tooltip(
          message: tooltip,
          triggerMode: TooltipTriggerMode.manual,
          child: IconButton(
            padding: EdgeInsets.zero,
            iconSize: 20,
            color: Theme.of(context).colorScheme.onSurface,
            icon: Icon(icon),
            onPressed: () {
              if (_pressStepped) return;
              HapticFeedback.selectionClick();
              _stepAndNotify(direction, field);
            },
          ),
        ),
      ),
    );
  }
}
