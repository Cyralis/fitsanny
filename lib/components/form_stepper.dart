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
    _controller.dispose();
    super.dispose();
  }

  void _increment() => _step(1);

  void _decrement() => _step(-1);

  void _step(int direction) {
    setState(() {
      // One decimal is all a weight shows; keep sums such as 62.3 + 1 exact.
      final next = widget.isInteger
          ? _currentValue.toInt() + direction
          : ((_currentValue + direction) * 10).round() / 10;
      _currentValue = next.clamp(widget.minValue, double.infinity);
      if (widget.isInteger) {
        _currentValue = _currentValue.toInt();
      }
      _controller.text = _formatValue(_currentValue);
    });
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
                ? _buildButton(
                    Icons.remove,
                    l10n.decreaseTooltip,
                    _decrement,
                    field,
                  )
                : null,
            suffixIcon: widget.showStepperButtons
                ? _buildButton(
                    Icons.add,
                    l10n.increaseTooltip,
                    _increment,
                    field,
                  )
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
        return widget.showLabel
            ? LabeledField(label: widget.label, child: input)
            : Semantics(label: widget.label, child: input);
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
    VoidCallback callback,
    FormFieldState<num> field,
  ) {
    final line = BorderSide(
      color: Theme.of(context).colorScheme.outlineVariant,
    );
    return Container(
      width: 40,
      height: 48,
      decoration: BoxDecoration(
        border: icon == Icons.remove
            ? BorderDirectional(end: line)
            : BorderDirectional(start: line),
      ),
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        iconSize: 20,
        color: Theme.of(context).colorScheme.onSurface,
        icon: Icon(icon),
        onPressed: () {
          HapticFeedback.selectionClick();
          callback();
          field.didChange(_currentValue);
          widget.onUserChanged?.call(_currentValue);
        },
      ),
    );
  }
}
