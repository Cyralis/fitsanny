import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';

class FormStepper extends StatefulWidget {
  final String name;
  final String label;
  final num step;
  final num initialValue;
  final bool isInteger;
  final num minValue;
  final bool showStepperButtons;

  const FormStepper({
    required this.name,
    required this.label,
    this.step = 0.1,
    this.initialValue = 0,
    this.isInteger = false,
    this.minValue = 0,
    this.showStepperButtons = true,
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
    return widget.isInteger
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
  }

  void _increment() {
    setState(() {
      _currentValue += widget.step;
      if (widget.isInteger) {
        _currentValue = _currentValue.toInt();
      }
      _controller.text = _formatValue(_currentValue);
    });
  }

  void _decrement() {
    setState(() {
      _currentValue = (_currentValue - widget.step).clamp(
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
    return FormBuilderField<num>(
      name: widget.name,
      initialValue: _currentValue,
      validator: (val) =>
          val == null || val < widget.minValue ? 'Invalid number' : null,
      builder: (field) {
        return InputDecorator(
          decoration: InputDecoration(
            labelText: widget.label,
            border: const OutlineInputBorder(),
            errorText: field.errorText,
          ),
          child: Row(
            children: [
              if (widget.showStepperButtons)
                _buildIconButton(Icons.remove, _decrement, field),
              Expanded(
                child: TextField(
                  controller: _controller,
                  textAlign: TextAlign.center,
                  inputFormatters: [
                    if (widget.isInteger)
                      FilteringTextInputFormatter.digitsOnly
                    else
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,1}'),
                      ),
                  ],
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: !widget.isInteger,
                    signed: false,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                  ),
                  onChanged: (val) => _onChanged(val, field),
                  onEditingComplete: () {
                    if (field.value != null) {
                      _controller.text = _formatValue(field.value!);
                    }
                    FocusScope.of(context).unfocus();
                  },
                ),
              ),
              if (widget.showStepperButtons)
                _buildIconButton(Icons.add, _increment, field),
            ],
          ),
        );
      },
    );
  }

  IconButton _buildIconButton(
    IconData icon,
    VoidCallback callback,
    FormFieldState<num> field,
  ) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      icon: Icon(icon),
      onPressed: () {
        callback();
        field.didChange(_currentValue);
      },
    );
  }
}
