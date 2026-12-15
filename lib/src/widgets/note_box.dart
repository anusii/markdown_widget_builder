/// Markdown that shows answers as they change.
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
import 'package:markdown_widget_builder/src/widgets/markdown_text.dart';

/// How a `%% Note` looks.

enum NoteStyle {
  plain,
  info,
  warning,
  error;

  /// The style named [text], or null for an unknown name.

  static NoteStyle? parse(String text) {
    for (final style in values) {
      if (style.name == text.trim()) return style;
    }
    return null;
  }
}

/// The markdown of a `%% Note`, with the answers it shows already put in:
/// as ordinary text when [style] is plain, otherwise in a box with an icon
/// and the colour of the style.

class NoteBox extends StatelessWidget {
  final String content;
  final NoteStyle style;

  const NoteBox({super.key, required this.content, required this.style});

  @override
  Widget build(BuildContext context) {
    if (content.trim().isEmpty) return const SizedBox.shrink();
    if (style == NoteStyle.plain) return MarkdownText(data: content);

    final scheme = Theme.of(context).colorScheme;
    final (icon, colour) = switch (style) {
      NoteStyle.info => (Icons.info_outline, scheme.primary),
      NoteStyle.warning => (
        Icons.warning_amber_rounded,
        Colors.orange.shade800,
      ),
      _ => (Icons.error_outline, scheme.error),
    };
    final text = TextStyle(fontSize: 16, color: colour);

    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colour.withValues(alpha: 0.08),
            border: Border.all(color: colour.withValues(alpha: 0.5)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: colour),
              const SizedBox(width: 10),
              Expanded(
                child: MarkdownBody(
                  data: content,
                  onTapLink: (text, href, title) => openLink(context, href),
                  styleSheet: MarkdownStyleSheet(p: text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
