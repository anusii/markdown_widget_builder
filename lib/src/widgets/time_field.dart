/// A text box for a time of day, with a button to set it to now.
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

import 'package:markdown_widget_builder/src/model/input_value.dart';
import 'package:markdown_widget_builder/src/widgets/content_width.dart';

/// A time of day on the 24-hour clock, typed as four digits that become
/// HH:MM, or set to the present with the clock button.
///
/// A complete time is kept as HH:MM:SS: a time typed in has no seconds, and
/// one set to now keeps them until the time is changed. While the time is
/// incomplete, what has been typed is kept as it is.

class TimeField extends StatefulWidget {
  /// Text shown inside the field's border, if any.

  final String? label;

  /// The time as kept: HH:MM:SS, or what has been typed so far.

  final String value;

  final ValueChanged<String> onChanged;

  /// Sets the time to now.

  final VoidCallback onNow;

  const TimeField({
    super.key,
    this.label,
    required this.value,
    required this.onChanged,
    required this.onNow,
  });

  @override
  State<TimeField> createState() => _TimeFieldState();
}

/// [value] as the field shows it: HH:MM for a complete time.

String _shown(String value) {
  final seconds = parseTime(value);
  return seconds == null ? value : formatTime(seconds).substring(0, 5);
}

class _TimeFieldState extends State<TimeField> {
  late final TextEditingController _controller = TextEditingController(
    text: _shown(widget.value),
  );

  @override
  void didUpdateWidget(TimeField oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Keep in step with a time set from elsewhere: the clock button, a
    // rule, or the survey started again.

    final shown = _shown(widget.value);
    if (shown != _controller.text) {
      _controller.value = TextEditingValue(
        text: shown,
        selection: TextSelection.collapsed(offset: shown.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _typed(String text) {
    final time = normaliseTime(text);

    // A time typed in has no seconds; one unchanged keeps its seconds.

    if (time != null && _shown(widget.value) == text) return;
    widget.onChanged(time ?? text);
  }

  @override
  Widget build(BuildContext context) {
    final text = _controller.text;
    final incomplete = text.isNotEmpty && parseTime(text) == null;
    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            inputFormatters: const [_TimeFormatter()],
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: widget.label,
              hintText: 'HH:MM',
              errorText: incomplete
                  ? 'Enter a 24 hour time, such as 07:30'
                  : null,
              suffixIcon: IconButton(
                tooltip: 'Set to now',
                icon: const Icon(Icons.schedule),
                onPressed: widget.onNow,
              ),
            ),
            onChanged: (text) {
              setState(() {});
              _typed(text);
            },
          ),
        ),
      ),
    );
  }
}

/// Lets only digits be typed, at most four, and puts the colon in after
/// the hours: 0732 becomes 07:32.

class _TimeFormatter extends TextInputFormatter {
  const _TimeFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final kept = digits.length > 4 ? digits.substring(0, 4) : digits;
    final text = kept.length > 2
        ? '${kept.substring(0, 2)}:${kept.substring(2)}'
        : kept;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
