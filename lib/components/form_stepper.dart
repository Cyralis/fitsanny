import 'package:fitsanny/components/labeled_field.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';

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

  const FormStepper({
    required this.name,
    required this.label,
    this.initialValue = 0,
    this.isInteger = false,
    this.minValue = 0,
    this.showStepperButtons = true,
    this.errorText,
    this.showLabel = true,
    super.key,
  });

  @override
  State<FormStepper> createState() => _FormStepperState();
}

class _FormStepperState extends State<FormStepper> {
  late TextEditingController _controller;
  late num _currentValue;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.initialValue;
    _controller = TextEditingController(text: _formatValue(_currentValue));
  }

  String _formatValue(num value) {
    return widget.isInteger || value == value.truncate()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
  }

  void _increment() {
    setState(() {
      _currentValue += 1;
      if (widget.isInteger) {
        _currentValue = _currentValue.toInt();
      }
      _controller.text = _formatValue(_currentValue);
    });
  }

  void _decrement() {
    setState(() {
      _currentValue = (_currentValue - 1).clamp(
        widget.minValue,
        double.infinity,
      );
      if (widget.isInteger) {
        _currentValue = _currentValue.toInt();
      }
      _controller.text = _formatValue(_currentValue);
    });
  }

  void _onChanged(String value, FormFieldState<num> field) {
    final val = widget.isInteger ? int.tryParse(value) : double.tryParse(value);
    final validValue = val != null && val >= widget.minValue ? val : null;
    field.didChange(validValue);
    if (validValue != null) _currentValue = validValue;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FormBuilderField<num>(
      name: widget.name,
      initialValue: _currentValue,
      validator: (val) => val == null || val < widget.minValue
          ? widget.errorText ?? l10n.invalidNumber
          : null,
      builder: (field) {
        final input = TextField(
          controller: _controller,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          inputFormatters: [
            if (widget.isInteger)
              FilteringTextInputFormatter.digitsOnly
            else ...[
              // Italian and German number pads only have a comma.
              FilteringTextInputFormatter.deny(',', replacementString: '.'),
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,1}')),
            ],
          ],
          keyboardType: TextInputType.numberWithOptions(
            decimal: !widget.isInteger,
            signed: false,
          ),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            errorText: field.errorText,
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
        return widget.showLabel
            ? LabeledField(label: widget.label, child: input)
            : Semantics(label: widget.label, child: input);
      },
    );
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
        },
      ),
    );
  }
}
