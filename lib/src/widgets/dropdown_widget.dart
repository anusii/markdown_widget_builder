/// Dropdown widget.
///
// Time-stamp: <Thursday 2024-11-14 21:33:15 +1100 Graham Williams>
///
/// Copyright (C) 2024, Software Innovation Institute, ANU.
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

import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/widgets/content_width.dart';

/// A dropdown list of options.
///
/// It shows [value], which the survey may change, e.g. when a rule fills it
/// in or its options change with another answer. A dropdown without options
/// is disabled.

class DropdownWidget extends StatelessWidget {
  /// Text shown inside the field's border, if any.

  final String? label;
  final List<String> options;

  /// The text shown for options that are not shown as their value.

  final Map<String, String> labels;

  final String? value;
  final ValueChanged<String?> onChanged;

  const DropdownWidget({
    super.key,
    this.label,
    required this.options,
    this.labels = const {},
    this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: DropdownButtonFormField<String>(
            // A new list of options gets a new field, as the old one may hold
            // a value that is no longer an option.

            key: ValueKey<String>(options.join('\n')),
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: label,
            ),
            // A stale value (e.g. after the markdown changed) must not reach
            // the dropdown, which asserts that its value is one of the items.

            initialValue: options.contains(value) ? value : null,

            // Fill the field, so that a long option is cut short with an
            // ellipsis rather than overflow a narrow row cell.
            isExpanded: true,
            items: [
              for (final option in options)
                DropdownMenuItem<String>(
                  value: option,
                  child: Text(
                    labels[option] ?? option,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}
