/// A button that shows markdown in a dialogue.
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

import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/widgets/content_width.dart';
import 'package:markdown_widget_builder/src/widgets/link_launcher.dart';

/// The `%% Popup` button: [label] on a button that opens [content], written
/// in markdown, in a dialogue headed [title]. A label of `?` makes a round
/// help button.

class PopupButton extends StatelessWidget {
  final String label;
  final String title;
  final String content;

  /// Text of the button that closes the dialogue.

  final String close;

  const PopupButton({
    super.key,
    required this.label,
    required this.title,
    required this.content,
    required this.close,
  });

  Future<void> _open(BuildContext context) => showDialog<void>(
    context: context,
    useRootNavigator: false,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.help_outline),
          const SizedBox(width: 8),
          Expanded(child: Text(title)),
          IconButton(
            tooltip: close,
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      content: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          child: MarkdownBody(
            data: content,
            onTapLink: (text, href, title) => openLink(context, href),
            styleSheet: MarkdownStyleSheet(
              p: const TextStyle(fontSize: 15, height: 1.5),
            ),
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(close),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final Widget button = label.trim() == '?'
        ? IconButton.filledTonal(
            tooltip: title,
            onPressed: () => _open(context),
            icon: const Icon(Icons.question_mark),
          )
        : OutlinedButton.icon(
            onPressed: () => _open(context),
            icon: const Icon(Icons.help_outline),
            label: Text(label),
          );
    return RowCellScope.maybeOf(context) == null
        ? Center(
            child: FractionallySizedBox(
              widthFactor: contentFactorOf(context),
              child: Align(alignment: Alignment.centerLeft, child: button),
            ),
          )
        : Align(alignment: Alignment.centerRight, child: button);
  }
}
