/// A box for a number, with buttons that step it if asked.
///
/// Copyright (C) 2026, Software Innovation Institute, ANU.
///
/// Licensed under the MIT License (the "License").
///
/// License: https://choosealicense.com/licenses/mit/.
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.
///
/// Authors: Tony Chen

library;

import 'package:flutter/services.dart';

import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/model/input_value.dart'
    show formatNumber;
import 'package:markdown_widget_builder/src/widgets/content_width.dart';

/// A box for a number. It shows [value], which the survey may change, and
/// says below it what is wrong with the number typed, as [check] finds.
/// With [spinner], buttons on either side step the number by [step].

class NumberField extends StatefulWidget {
  /// Text shown inside the field's border, if any.

  final String? label;
  final String value;
  final bool decimal;
  final double step;
  final double? min;
  final double? max;
  final bool spinner;

  /// What is wrong with the text typed, or null.

  final String? Function(String text) check;

  final ValueChanged<String> onChanged;

  const NumberField({
    super.key,
    this.label,
    required this.value,
    required this.decimal,
    required this.step,
    required this.check,
    required this.onChanged,
    this.min,
    this.max,
    this.spinner = false,
  });

  @override
  State<NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<NumberField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  // True while the text is replaced by a value from the survey, which is
  // not the user typing.

  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (_syncing) return;
      setState(() {});
      widget.onChanged(_controller.text);
    });
  }

  @override
  void didUpdateWidget(NumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _syncing = true;
      _controller.text = widget.value;
      _syncing = false;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _step(int direction) {
    // An empty box starts from the lowest number allowed, or 0.

    final current = double.tryParse(_controller.text.trim());
    var next = current == null
        ? (widget.min ?? 0)
        : current + direction * widget.step;
    if (widget.min != null && next < widget.min!) next = widget.min!;
    if (widget.max != null && next > widget.max!) next = widget.max!;
    _controller.text = formatNumber(next);
  }

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: _controller,
      keyboardType: TextInputType.numberWithOptions(
        decimal: widget.decimal,
        signed: widget.min == null || widget.min! < 0,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(widget.decimal ? r'[0-9.\-]' : r'[0-9\-]'),
        ),
      ],
      textAlign: widget.spinner ? TextAlign.center : TextAlign.start,
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        labelText: widget.label,
        errorText: widget.check(_controller.text),
        errorMaxLines: 3,
      ),
    );
    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: widget.spinner
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StepButton(icon: Icons.remove, onPressed: () => _step(-1)),
                    Expanded(child: field),
                    _StepButton(icon: Icons.add, onPressed: () => _step(1)),
                  ],
                )
              : field,
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _StepButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    child: IconButton.filledTonal(icon: Icon(icon), onPressed: onPressed),
  );
}
