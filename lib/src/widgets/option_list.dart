/// Layout of the options of a radio or checkbox group.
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

import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/widgets/content_width.dart';

/// The options of a radio or checkbox group, one per line or, when
/// [horizontal], side by side, followed by half a line of space.

class OptionList extends StatelessWidget {
  final List<Widget> rows;

  /// Whether the options are laid out side by side, wrapping as needed.

  final bool horizontal;

  const OptionList({super.key, required this.rows, this.horizontal = false});

  @override
  Widget build(BuildContext context) {
    final fontSize = Theme.of(context).textTheme.bodyLarge?.fontSize ?? 14.0;
    final halfLine = fontSize * 1.2 / 2;

    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: Padding(
          padding: EdgeInsets.only(bottom: halfLine),
          child: horizontal
              ? Wrap(
                  spacing: 12,
                  children: [
                    for (final row in rows)
                      IntrinsicWidth(child: OptionScope(child: row)),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: rows,
                ),
        ),
      ),
    );
  }
}

/// Marks an option laid out side by side with others, which takes only the
/// width of its label rather than the whole line.

class OptionScope extends InheritedWidget {
  const OptionScope({super.key, required super.child});

  static bool inline(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OptionScope>() != null;

  @override
  bool updateShouldNotify(OptionScope oldWidget) => false;
}

/// One option: its control on the left and its label wrapping beside it.
/// Tapping the label has the same effect as tapping the control.

class OptionRow extends StatelessWidget {
  final Widget control;
  final String label;
  final VoidCallback onTap;

  const OptionRow({
    super.key,
    required this.control,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = Padding(
      // Line the first line of the label up with the control.

      padding: const EdgeInsets.only(top: 6.0, right: 4.0),
      child: Text(label),
    );
    return InkWell(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          control,
          if (OptionScope.inline(context)) text else Expanded(child: text),
        ],
      ),
    );
  }
}
